package app.cyckling.ble

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothGattDescriptor
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanFilter
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.ContentValues
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Environment
import android.os.ParcelUuid
import android.provider.MediaStore
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.UsedByGodot
import java.io.File
import java.util.ArrayDeque
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ConcurrentLinkedQueue

/**
 * Raw Bluetooth LE access for the Android build, exposed to Godot as the `CycklingBle` singleton.
 *
 * Android calls back on Binder threads, so events are queued and drained by [poll] as
 * `type|id|hex|text` strings; nothing calls into Godot from another thread. Android allows one GATT
 * operation in flight per device, so subscribe and write go through a per-device queue.
 */
@SuppressLint("MissingPermission") // permissions are requested from Godot before scanning; failures are reported as events
class CycklingBlePlugin(godot: Godot) : GodotPlugin(godot) {

    private val events = ConcurrentLinkedQueue<String>()
    private val found = ConcurrentHashMap<String, BluetoothDevice>()
    private val gatts = ConcurrentHashMap<String, BluetoothGatt>()
    private val queues = ConcurrentHashMap<String, ArrayDeque<(BluetoothGatt) -> Boolean>>()
    private var scanning = false
    private var scanAll = false

    override fun getPluginName() = "CycklingBle"

    private val manager get() = activity?.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager

    @UsedByGodot
    fun isAvailable(): Boolean = unavailableReason().isEmpty()

    @UsedByGodot
    fun unavailableReason(): String {
        val adapter = manager?.adapter ?: return "This device has no Bluetooth."
        if (!hasPermissions()) return "Bluetooth permission was not granted."
        if (!adapter.isEnabled) return "Bluetooth is turned off."
        return ""
    }

    @UsedByGodot
    fun scan(kind: String, all: Boolean) {
        val scanner = manager?.adapter?.bluetoothLeScanner
        if (scanner == null || !isAvailable()) {
            emit("failed", "", unavailableReason().ifEmpty { "Bluetooth scanner unavailable." })
            return
        }
        val services = when (kind) {
            "hr" -> listOf(HEART_RATE)
            "controller" -> listOf(ZWIFT_RIDE, ZWIFT_SERVICE)
            "any" -> ALL_SERVICES
            else -> listOf(FTMS, CYCLING_POWER)
        }
        // "Show all devices": no filter, and nameless results are skipped (see onScanResult).
        scanAll = all
        val filters = if (all) emptyList() else services.map { ScanFilter.Builder().setServiceUuid(ParcelUuid(uuid(it))).build() }
        val settings = ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build()
        stopScan()
        found.clear()
        try {
            scanner.startScan(filters, settings, scanCallback)
            scanning = true
        } catch (e: SecurityException) {
            emit("failed", "", "Bluetooth permission was not granted.")
        }
    }

    @UsedByGodot
    fun stopScan() {
        if (!scanning) return
        scanning = false
        try {
            manager?.adapter?.bluetoothLeScanner?.stopScan(scanCallback)
        } catch (_: SecurityException) {
        }
    }

    @UsedByGodot
    fun connectDevice(id: String) {
        // A reconnection after a drop may come after another scan cleared found; the id is the MAC address.
        val device = found[id] ?: runCatching { manager?.adapter?.getRemoteDevice(id) }.getOrNull()
            ?: run { emit("failed", id, "That device is no longer in range."); return }
        try {
            gatts[id] = device.connectGatt(activity, false, gattCallback, BluetoothDevice.TRANSPORT_LE)
        } catch (e: SecurityException) {
            emit("failed", id, "Bluetooth permission was not granted.")
        }
    }

    /** Characteristics are named by their 16-bit id, like "2ad2" ("0002"-"0004" are the Zwift ones). */
    @UsedByGodot
    fun subscribe(id: String, characteristic: String) = enqueue(id) { gatt ->
        val c = find(gatt, characteristic) ?: return@enqueue false.also { emit("failed", id, "Characteristic $characteristic not found.") }
        gatt.setCharacteristicNotification(c, true)
        val ccc = c.getDescriptor(CCC) ?: return@enqueue false
        val value = if (c.properties and BluetoothGattCharacteristic.PROPERTY_INDICATE != 0)
            BluetoothGattDescriptor.ENABLE_INDICATION_VALUE else BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE
        if (Build.VERSION.SDK_INT >= 33) {
            gatt.writeDescriptor(ccc, value) == BluetoothGatt.GATT_SUCCESS
        } else {
            @Suppress("DEPRECATION")
            ccc.value = value
            @Suppress("DEPRECATION")
            gatt.writeDescriptor(ccc)
        }
    }

    @UsedByGodot
    fun write(id: String, characteristic: String, bytes: ByteArray) = enqueue(id) { gatt ->
        val c = find(gatt, characteristic) ?: return@enqueue false.also { emit("failed", id, "Characteristic $characteristic not found.") }
        // with response, as the FTMS control point needs; the Zwift command characteristic may only take it without
        val type = if (c.properties and BluetoothGattCharacteristic.PROPERTY_WRITE != 0)
            BluetoothGattCharacteristic.WRITE_TYPE_DEFAULT else BluetoothGattCharacteristic.WRITE_TYPE_NO_RESPONSE
        if (Build.VERSION.SDK_INT >= 33) {
            gatt.writeCharacteristic(c, bytes, type) == BluetoothGatt.GATT_SUCCESS
        } else {
            @Suppress("DEPRECATION")
            c.value = bytes
            c.writeType = type
            @Suppress("DEPRECATION")
            gatt.writeCharacteristic(c)
        }
    }

    @UsedByGodot
    fun disconnectDevice(id: String) {
        gatts.remove(id)?.let {
            it.disconnect()
            it.close()
        }
        queues.remove(id)
    }

    /** Events since the last call, each as "type|id|hex|text". */
    @UsedByGodot
    fun poll(): Array<String> {
        val out = ArrayList<String>()
        while (true) out.add(events.poll() ?: break)
        return out.toTypedArray()
    }

    /** Saves a file to the public Downloads folder; returns "" on success or the error. */
    @UsedByGodot
    fun saveToDownloads(name: String, mime: String, bytes: ByteArray): String {
        val context = activity ?: return "The app is not ready."
        return try {
            if (Build.VERSION.SDK_INT >= 29) {
                val values = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, name)
                    put(MediaStore.Downloads.MIME_TYPE, mime)
                }
                val uri = context.contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                    ?: return "Downloads is not available."
                context.contentResolver.openOutputStream(uri)?.use { it.write(bytes) } ?: return "Could not open the file."
            } else {
                @Suppress("DEPRECATION")
                val dir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
                dir.mkdirs()
                File(dir, name).writeBytes(bytes)
            }
            ""
        } catch (e: Exception) {
            e.message ?: e.toString()
        }
    }

    private val scanCallback = object : ScanCallback() {
        override fun onScanResult(callbackType: Int, result: ScanResult) {
            val id = result.device.address
            val deviceName = result.scanRecord?.deviceName ?: safeName(result.device)
            if (scanAll && deviceName == null) return
            if (found.putIfAbsent(id, result.device) == null) {
                // "<rssi>|<services>|<name>": the name last so it may contain "|".
                val services = result.scanRecord?.serviceUuids.orEmpty().map { shortId(it.uuid) }.filter { it in ALL_SERVICES.map(::hex) }
                emit("found", id, "${result.rssi}|${services.joinToString(",")}|${deviceName ?: "Bluetooth device"}")
            }
        }

        override fun onScanFailed(errorCode: Int) {
            scanning = false
            emit("failed", "", "Bluetooth scan failed (code $errorCode).")
        }
    }

    private val gattCallback = object : BluetoothGattCallback() {
        override fun onConnectionStateChange(gatt: BluetoothGatt, status: Int, newState: Int) {
            val id = gatt.device.address
            if (newState == BluetoothProfile.STATE_CONNECTED) {
                gatt.discoverServices()
            } else if (newState == BluetoothProfile.STATE_DISCONNECTED) {
                gatt.close()
                queues.remove(id)
                if (gatts.remove(id) != null) emit("disconnected", id, "")
            }
        }

        override fun onServicesDiscovered(gatt: BluetoothGatt, status: Int) {
            val ids = gatt.services.map { shortId(it.uuid) }.filter { it in ALL_SERVICES.map(::hex) }
            emit("connected", gatt.device.address, ids.joinToString(","))
        }

        override fun onDescriptorWrite(gatt: BluetoothGatt, descriptor: BluetoothGattDescriptor, status: Int) = next(gatt)

        override fun onCharacteristicWrite(gatt: BluetoothGatt, characteristic: BluetoothGattCharacteristic, status: Int) {
            if (status != BluetoothGatt.GATT_SUCCESS) emit("failed", gatt.device.address, "Write failed (status $status).")
            next(gatt)
        }

        override fun onCharacteristicChanged(gatt: BluetoothGatt, characteristic: BluetoothGattCharacteristic, value: ByteArray) =
            emit("notified", gatt.device.address, shortId(characteristic.uuid), value)

        @Deprecated("Android 12 and older")
        @Suppress("DEPRECATION")
        override fun onCharacteristicChanged(gatt: BluetoothGatt, characteristic: BluetoothGattCharacteristic) {
            if (Build.VERSION.SDK_INT < 33) emit("notified", gatt.device.address, shortId(characteristic.uuid), characteristic.value ?: ByteArray(0))
        }
    }

    /** Runs operations one at a time per device; an operation returns false when it didn't start. */
    private fun enqueue(id: String, operation: (BluetoothGatt) -> Boolean) {
        val queue = queues.getOrPut(id) { ArrayDeque() }
        val start: Boolean
        synchronized(queue) {
            queue.add(operation)
            start = queue.size == 1
        }
        if (start) runHead(id)
    }

    private fun next(gatt: BluetoothGatt) {
        val id = gatt.device.address
        val queue = queues[id] ?: return
        synchronized(queue) { queue.pollFirst() }
        runHead(id)
    }

    private fun runHead(id: String) {
        val queue = queues[id] ?: return
        val gatt = gatts[id] ?: return
        while (true) {
            val operation = synchronized(queue) { queue.peekFirst() } ?: return
            val started = try { operation(gatt) } catch (e: SecurityException) { false }
            if (started) return
            synchronized(queue) { queue.pollFirst() } // didn't start: no callback will come, move on
        }
    }

    private fun find(gatt: BluetoothGatt, characteristic: String): BluetoothGattCharacteristic? {
        val target = uuid(characteristic.toInt(16))
        return gatt.services.firstNotNullOfOrNull { service -> service.characteristics.firstOrNull { it.uuid == target } }
    }

    private fun hasPermissions(): Boolean {
        val context = activity ?: return false
        val needed = if (Build.VERSION.SDK_INT >= 31)
            listOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT)
        else listOf(Manifest.permission.ACCESS_FINE_LOCATION)
        return needed.all { context.checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }
    }

    private fun safeName(device: BluetoothDevice): String? = try { device.name } catch (_: SecurityException) { null }

    private fun emit(type: String, id: String, text: String, bytes: ByteArray = ByteArray(0)) {
        events.add("$type|$id|${bytes.joinToString("") { "%02x".format(it) }}|$text")
    }

    private companion object {
        const val FTMS = 0x1826
        const val CYCLING_POWER = 0x1818
        const val HEART_RATE = 0x180d
        const val ZWIFT_RIDE = 0xfc82
        const val ZWIFT_SERVICE = 0x0001
        val ALL_SERVICES = listOf(FTMS, CYCLING_POWER, HEART_RATE, ZWIFT_RIDE, ZWIFT_SERVICE)
        val CCC: UUID = uuid(0x2902)

        // No SIG service or characteristic uses 0x0001-0x0004, so those ids name the Zwift controller ones.
        fun uuid(short: Int): UUID = UUID.fromString(
            if (short in 1..4) String.format("%08x-19ca-4651-86e5-fa29dcdd09d1", short)
            else String.format("0000%04x-0000-1000-8000-00805f9b34fb", short))
        fun hex(short: Int) = String.format("%04x", short)
        fun shortId(uuid: UUID) = String.format("%04x", (uuid.mostSignificantBits ushr 32).toInt() and 0xffff)
    }
}

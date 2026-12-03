class_name WebBleBackend
extends BleBackend
## Web Bluetooth backend (Chrome, Edge). A small JS shim does the GATT calls and reports back through one callback.

const SHIM := """
window.cycklingBle = (() => {
  const devices = {};
  let nextId = 1;
  let queue = Promise.resolve();
  // Short ids 0001-0004 are the Zwift controller's vendor UUIDs; no SIG service or characteristic uses them.
  const uuid = (h) => (parseInt(h, 16) <= 4 ? '0000000' + h.slice(3) + '-19ca-4651-86e5-fa29dcdd09d1' : parseInt(h, 16));
  const known = ['1826', '1818', '180d', 'fc82', '0001'];
  const enqueue = (job) => (queue = queue.then(job, job));
  const api = {
    onEvent: null,
    emit(type, id, a, b) { if (api.onEvent) api.onEvent(type, id, a, b); },
    available: () => !!(navigator.bluetooth && navigator.bluetooth.requestDevice),
    async scan(kind, all) {
      try {
        const trainer = [{services: [0x1826]}, {services: [0x1818]}];
        const hr = [{services: [0x180d]}];
        const controller = [{services: [0xfc82]}, {services: [uuid('0001')]}, {namePrefix: 'Zwift'}];
        const filters = kind === 'hr' ? hr : kind === 'controller' ? controller
          : kind === 'any' ? trainer.concat(hr, controller) : trainer;
        const optionalServices = known.map(uuid);
        const device = await navigator.bluetooth.requestDevice(all ? {acceptAllDevices: true, optionalServices} : {filters, optionalServices});
        const id = String(nextId++);
        devices[id] = {device, services: {}, chars: {}};
        device.addEventListener('gattserverdisconnected', () => api.emit('disconnected', id, '', ''));
        api.emit('found', id, device.name || 'Bluetooth device', '');
      } catch (e) { api.emit('failed', '', String(e.message || e), ''); }
    },
    async open(id) {
      try {
        const d = devices[id];
        const server = await d.device.gatt.connect();
        const found = [];
        for (const s of known) {
          try { d.services[s] = await server.getPrimaryService(uuid(s)); found.push(s); } catch (e) {}
        }
        api.emit('connected', id, found.join(','), '');
      } catch (e) { api.emit('failed', id, String(e.message || e), ''); }
    },
    async characteristic(id, service, c) {
      const d = devices[id];
      if (!d.chars[c]) d.chars[c] = await d.services[service].getCharacteristic(uuid(c));
      return d.chars[c];
    },
    subscribe(id, service, c) {
      enqueue(async () => {
        try {
          const ch = await api.characteristic(id, service, c);
          ch.addEventListener('characteristicvaluechanged', (ev) => {
            const v = ev.target.value;
            api.emit('notified', id, c, Array.from(new Uint8Array(v.buffer, v.byteOffset, v.byteLength)).join(','));
          });
          await ch.startNotifications();
        } catch (e) { api.emit('failed', id, String(e.message || e), ''); }
      });
    },
    write(id, service, c, csv) {
      enqueue(async () => {
        try {
          const ch = await api.characteristic(id, service, c);
          const bytes = new Uint8Array(csv.split(',').map(Number));
          await (ch.properties.write ? ch.writeValueWithResponse(bytes) : ch.writeValueWithoutResponse(bytes));
        } catch (e) { api.emit('failed', id, String(e.message || e), ''); }
      });
    },
    close(id) { const d = devices[id]; if (d && d.device.gatt.connected) d.device.gatt.disconnect(); },
  };
  return api;
})();
"""

var _js: JavaScriptObject
var _callback: JavaScriptObject  # kept alive: JS holds only a weak handle


func _init() -> void:
	picks_device = true
	JavaScriptBridge.eval(SHIM, true)
	_js = JavaScriptBridge.get_interface("cycklingBle")
	_callback = JavaScriptBridge.create_callback(_on_event)
	_js.onEvent = _callback


func is_available() -> bool:
	return _js.available()


func scan(kind: String, all := false) -> void:
	_js.scan(kind, all)


func connect_device(id: String) -> void:
	_js.open(id)


func subscribe(id: String, service: String, characteristic: String) -> void:
	_js.subscribe(id, service, characteristic)


func write(id: String, service: String, characteristic: String, bytes: PackedByteArray) -> void:
	_js.write(id, service, characteristic, ",".join(Array(bytes).map(str)))


func disconnect_device(id: String) -> void:
	_js.close(id)


func _on_event(args: Array) -> void:
	var type: String = args[0]
	var id: String = args[1]
	match type:
		"found": device_found.emit(id, args[2], 0, PackedStringArray())  # the chooser already filtered
		"connected": connected.emit(id, PackedStringArray(String(args[2]).split(",", false)))
		"disconnected": disconnected.emit(id)
		"notified": notified.emit(id, args[2], PackedByteArray(Array(String(args[3]).split(",", false)).map(func(s): return s.to_int())))
		"failed": failed.emit(id, "Bluetooth: " + String(args[2]))

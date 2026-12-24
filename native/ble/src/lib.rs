//! Raw Bluetooth LE access for the desktop builds, exposed to Godot as `NativeBle`.
//!
//! A background thread runs btleplug on a Tokio runtime. GDScript sends commands through the
//! `NativeBle` methods and drains events with `poll()`; nothing calls into Godot from the worker.
//! Events use the same vocabulary as the web shim: found, connected, notified, disconnected,
//! failed, plus available/unavailable once the adapter has been checked.

use std::collections::{HashMap, HashSet};
use std::sync::mpsc as std_mpsc;
use std::sync::{Arc, Mutex};

use btleplug::api::bleuuid::uuid_from_u16;
use btleplug::api::{Central, CentralEvent, CharPropFlags, Characteristic, Manager as _, Peripheral as _, ScanFilter, WriteType};
use btleplug::platform::{Adapter, Manager, Peripheral};
use futures::StreamExt;
use godot::prelude::*;
use tokio::sync::mpsc;
use uuid::Uuid;

struct RoulibrrBle;

#[gdextension]
unsafe impl ExtensionLibrary for RoulibrrBle {}

const FTMS: u16 = 0x1826;
const CYCLING_POWER: u16 = 0x1818;
const HEART_RATE: u16 = 0x180d;
const ZWIFT_RIDE: u16 = 0xfc82;
/// Zwift controllers' vendor base: 0000000N-19CA-4651-86E5-FA29DCDD09D1, N = 1 (service) to 4.
/// Zwift, Inc.; the first byte of its manufacturer data is the device type.
const ZWIFT_MANUFACTURER: u16 = 0x094A;
const ZWIFT_BASE: u128 = 0x00000000_19ca_4651_86e5_fa29dcdd09d1;
/// Short ids of the services the app uses, as reported to GDScript.
const KNOWN: [&str; 5] = ["1826", "1818", "180d", "fc82", "0001"];

enum Command {
    /// Services to filter on, and whether to list every named device instead ("Show all devices").
    Scan(Vec<Uuid>, bool),
    StopScan,
    Connect(String),
    Subscribe(String, Uuid),
    Write(String, Uuid, Vec<u8>),
    Disconnect(String),
}

struct Event {
    kind: &'static str,
    id: String,
    text: String,
    bytes: Vec<u8>,
}

impl Event {
    fn new(kind: &'static str, id: &str, text: impl Into<String>) -> Self {
        Event { kind, id: id.to_string(), text: text.into(), bytes: Vec::new() }
    }
}

#[derive(GodotClass)]
#[class(base = RefCounted)]
struct NativeBle {
    commands: mpsc::UnboundedSender<Command>,
    events: Mutex<std_mpsc::Receiver<Event>>,
    available: Arc<Mutex<bool>>,
}

#[godot_api]
impl IRefCounted for NativeBle {
    fn init(_base: Base<RefCounted>) -> Self {
        let (command_tx, command_rx) = mpsc::unbounded_channel();
        let (event_tx, event_rx) = std_mpsc::channel();
        let available = Arc::new(Mutex::new(false));
        let worker_available = available.clone();
        std::thread::spawn(move || {
            let runtime = tokio::runtime::Builder::new_multi_thread().enable_all().build();
            match runtime {
                Ok(rt) => rt.block_on(worker(command_rx, event_tx, worker_available)),
                Err(e) => {
                    let _ = event_tx.send(Event::new("unavailable", "", format!("Bluetooth thread failed: {e}")));
                }
            }
        });
        NativeBle { commands: command_tx, events: Mutex::new(event_rx), available }
    }
}

#[godot_api]
impl NativeBle {
    #[func]
    fn is_available(&self) -> bool {
        *self.available.lock().unwrap()
    }

    /// kind is "trainer" (FTMS or Cycling Power), "hr", "controller" (Zwift Click, Ride, Play) or "any" (all of them).
    /// all lists every named device, for trainers that don't advertise their services.
    #[func]
    fn scan(&self, kind: GString, all: bool) {
        let services = match kind.to_string().as_str() {
            "hr" => vec![uuid_from_u16(HEART_RATE)],
            "controller" => vec![uuid_from_u16(ZWIFT_RIDE), zwift_uuid(1)],
            "any" => vec![uuid_from_u16(FTMS), uuid_from_u16(CYCLING_POWER), uuid_from_u16(HEART_RATE), uuid_from_u16(ZWIFT_RIDE), zwift_uuid(1)],
            _ => vec![uuid_from_u16(FTMS), uuid_from_u16(CYCLING_POWER)],
        };
        self.send(Command::Scan(services, all));
    }

    #[func]
    fn stop_scan(&self) {
        self.send(Command::StopScan);
    }

    #[func]
    fn connect_device(&self, id: GString) {
        self.send(Command::Connect(id.to_string()));
    }

    /// Characteristics are looked up by their 16-bit id, like "2ad2" ("0002"-"0004" are the Zwift ones).
    #[func]
    fn subscribe(&self, id: GString, characteristic: GString) {
        if let Some(uuid) = short_uuid(&characteristic.to_string()) {
            self.send(Command::Subscribe(id.to_string(), uuid));
        }
    }

    #[func]
    fn write(&self, id: GString, characteristic: GString, bytes: PackedByteArray) {
        if let Some(uuid) = short_uuid(&characteristic.to_string()) {
            self.send(Command::Write(id.to_string(), uuid, bytes.to_vec()));
        }
    }

    #[func]
    fn disconnect_device(&self, id: GString) {
        self.send(Command::Disconnect(id.to_string()));
    }

    /// Events since the last call, each as [kind, id, text, bytes].
    #[func]
    fn poll(&self) -> VarArray {
        let mut out = VarArray::new();
        for event in self.events.lock().unwrap().try_iter() {
            let bytes = PackedByteArray::from(event.bytes.as_slice());
            out.push(&varray![event.kind, event.id, event.text, &bytes].to_variant());
        }
        out
    }
}

impl NativeBle {
    fn send(&self, command: Command) {
        let _ = self.commands.send(command);
    }
}

fn short_uuid(hex: &str) -> Option<Uuid> {
    // No SIG service or characteristic uses 0x0001-0x0004, so those ids name the Zwift ones.
    u16::from_str_radix(hex, 16).ok().map(|id| if (1..=4).contains(&id) { zwift_uuid(id) } else { uuid_from_u16(id) })
}

fn zwift_uuid(id: u16) -> Uuid {
    Uuid::from_u128(ZWIFT_BASE | (id as u128) << 96)
}

/// The 16-bit id of a standard Bluetooth SIG UUID, as lowercase hex.
fn short_hex(uuid: &Uuid) -> String {
    format!("{:04x}", (uuid.as_u128() >> 96) as u16)
}

async fn worker(mut commands: mpsc::UnboundedReceiver<Command>, events: std_mpsc::Sender<Event>, available: Arc<Mutex<bool>>) {
    let adapter = match first_adapter().await {
        Ok(adapter) => adapter,
        Err(reason) => {
            let _ = events.send(Event::new("unavailable", "", reason));
            while commands.recv().await.is_some() {}  // keep the channel alive; nothing can be done
            return;
        }
    };
    let mut central_events = match adapter.events().await {
        Ok(stream) => stream,
        Err(e) => {
            let _ = events.send(Event::new("unavailable", "", format!("Bluetooth events unavailable: {e}")));
            return;
        }
    };
    *available.lock().unwrap() = true;
    let _ = events.send(Event::new("available", "", ""));
    let mut peripherals: HashMap<String, Peripheral> = HashMap::new();
    let mut reported: HashSet<String> = HashSet::new();
    let mut wanted: Vec<Uuid> = Vec::new();
    let mut scan_all = false;
    loop {
        tokio::select! {
            command = commands.recv() => {
                let Some(command) = command else { return };
                handle(command, &adapter, &mut peripherals, &mut reported, &mut wanted, &mut scan_all, &events).await;
            }
            Some(event) = central_events.next() => match event {
                CentralEvent::DeviceDiscovered(id) | CentralEvent::DeviceUpdated(id) => {
                    let key = id.to_string();
                    if wanted.is_empty() || reported.contains(&key) {
                        continue;
                    }
                    let Ok(peripheral) = adapter.peripheral(&id).await else { continue };
                    report(peripheral, &wanted, scan_all, &mut peripherals, &mut reported, &events).await;
                }
                CentralEvent::DeviceDisconnected(id) => {
                    let key = id.to_string();
                    if peripherals.contains_key(&key) {
                        let _ = events.send(Event::new("disconnected", &key, ""));
                    }
                }
                _ => {}
            }
        }
    }
}

/// Sends "found" for a peripheral that matches the scan, once per scan.
async fn report(
    peripheral: Peripheral,
    wanted: &[Uuid],
    scan_all: bool,
    peripherals: &mut HashMap<String, Peripheral>,
    reported: &mut HashSet<String>,
    events: &std_mpsc::Sender<Event>,
) {
    let key = peripheral.id().to_string();
    let Ok(Some(props)) = peripheral.properties().await else { return };
    let listed = if scan_all { props.local_name.is_some() } else { props.services.iter().any(|s| wanted.contains(s)) };
    if listed && reported.insert(key.clone()) {
        let mut name = props.local_name.unwrap_or_else(|| "Bluetooth device".to_string());
        // A Click v2 is two pods with one name; Zwift locks the left one, so the rider must see which is which.
        match props.manufacturer_data.get(&ZWIFT_MANUFACTURER).and_then(|d| d.first()) {
            Some(0x0A) => name.push_str(" (right)"),
            Some(0x0B) => name.push_str(" (left)"),
            _ => {}
        }
        let services: Vec<String> = props.services.iter().map(short_hex).filter(|s| KNOWN.contains(&s.as_str())).collect();
        // Keep a connected device's object: a fresh one has no discovered characteristics, so writes would fail.
        peripherals.entry(key.clone()).or_insert(peripheral);
        // "<rssi>|<services>|<name>": the name last so it may contain "|"; rssi 0 is unknown.
        let text = format!("{}|{}|{}", props.rssi.unwrap_or(0), services.join(","), name);
        let _ = events.send(Event::new("found", &key, text));
    }
}

async fn first_adapter() -> Result<Adapter, String> {
    let manager = Manager::new().await.map_err(|e| format!("Bluetooth is not available: {e}"))?;
    let adapters = manager.adapters().await.map_err(|e| format!("Bluetooth is not available: {e}"))?;
    adapters.into_iter().next().ok_or_else(|| "No Bluetooth adapter found.".to_string())
}

async fn handle(
    command: Command,
    adapter: &Adapter,
    peripherals: &mut HashMap<String, Peripheral>,
    reported: &mut HashSet<String>,
    wanted: &mut Vec<Uuid>,
    scan_all: &mut bool,
    events: &std_mpsc::Sender<Event>,
) {
    let fail = |id: &str, message: String| {
        let _ = events.send(Event::new("failed", id, message));
    };
    match command {
        Command::Scan(services, all) => {
            reported.clear();
            *wanted = services.clone();
            *scan_all = all;
            let filter = if all { ScanFilter::default() } else { ScanFilter { services } };
            // A scan already running keeps its old service filter and BlueZ refuses a second one ("in progress").
            let _ = adapter.stop_scan().await;
            if let Err(e) = adapter.start_scan(filter).await {
                return fail("", format!("Could not scan: {e}"));
            }
            // A device the system holds connected (often a paired one) no longer advertises, so list it now.
            for peripheral in adapter.peripherals().await.unwrap_or_default() {
                if peripheral.is_connected().await.unwrap_or(false) {
                    report(peripheral, wanted, *scan_all, peripherals, reported, events).await;
                }
            }
        }
        Command::StopScan => {
            wanted.clear();
            *scan_all = false;
            let _ = adapter.stop_scan().await;
        }
        Command::Connect(id) => {
            // Not seen in this session: a remembered device the system already knows (paired, connected or cached).
            if !peripherals.contains_key(&id) {
                let known = adapter.peripherals().await.unwrap_or_default();
                if let Some(peripheral) = known.into_iter().find(|p| p.id().to_string() == id) {
                    peripherals.insert(id.clone(), peripheral);
                }
            }
            let Some(peripheral) = peripherals.get(&id).cloned() else {
                return fail(&id, "That device is no longer in range.".to_string());
            };
            if let Err(e) = connect(&peripheral).await {
                return fail(&id, format!("Could not connect: {e}"));
            }
            let services: Vec<String> = peripheral
                .services()
                .iter()
                .map(|s| short_hex(&s.uuid))
                .filter(|s| KNOWN.contains(&s.as_str()))
                .collect();
            let _ = events.send(Event::new("connected", &id, services.join(",")));
            let notify_events = events.clone();
            let notify_id = id.clone();
            tokio::spawn(async move {
                let Ok(mut stream) = peripheral.notifications().await else { return };
                while let Some(n) = stream.next().await {
                    let mut event = Event::new("notified", &notify_id, short_hex(&n.uuid));
                    event.bytes = n.value;
                    if notify_events.send(event).is_err() {
                        return;
                    }
                }
            });
        }
        Command::Subscribe(id, uuid) => match find(peripherals, &id, uuid) {
            Some((peripheral, characteristic)) => {
                if let Err(e) = peripheral.subscribe(&characteristic).await {
                    fail(&id, format!("Could not subscribe: {e}"));
                }
            }
            None => fail(&id, format!("Characteristic {} not found.", short_hex(&uuid))),
        },
        Command::Write(id, uuid, bytes) => match find(peripherals, &id, uuid) {
            Some((peripheral, characteristic)) => {
                // The Zwift command characteristic may only take writes without response.
                let kind = if characteristic.properties.contains(CharPropFlags::WRITE) { WriteType::WithResponse } else { WriteType::WithoutResponse };
                if let Err(e) = peripheral.write(&characteristic, &bytes, kind).await {
                    fail(&id, format!("Could not write: {e}"));
                }
            }
            None => fail(&id, format!("Characteristic {} not found.", short_hex(&uuid))),
        },
        Command::Disconnect(id) => {
            if let Some(peripheral) = peripherals.get(&id) {
                let _ = peripheral.disconnect().await;
            }
        }
    }
}

async fn connect(peripheral: &Peripheral) -> btleplug::Result<()> {
    if !peripheral.is_connected().await? {
        peripheral.connect().await?;
    }
    peripheral.discover_services().await
}

fn find(peripherals: &HashMap<String, Peripheral>, id: &str, uuid: Uuid) -> Option<(Peripheral, Characteristic)> {
    let peripheral = peripherals.get(id)?;
    let characteristic = peripheral.characteristics().into_iter().find(|c| c.uuid == uuid)?;
    Some((peripheral.clone(), characteristic))
}

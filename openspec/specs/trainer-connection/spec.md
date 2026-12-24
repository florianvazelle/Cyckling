# trainer-connection Specification

## Purpose

Discovers, pairs and keeps connections to smart trainers, power meters and heart rate straps (or a simulated trainer), and turns what they send into live ride data.

## Requirements


### Requirement: Supported device profiles
The system SHALL connect to devices exposing Fitness Machine (FTMS), Cycling Power or Heart Rate Bluetooth services. A device with FTMS SHALL be used as a controllable trainer, a device with only Cycling Power as a power-only source, and a Heart Rate device as the heart rate source.

#### Scenario: FTMS trainer
- **WHEN** the user pairs a device that exposes FTMS
- **THEN** it is shown as a controllable trainer and its power, cadence and speed become live values

#### Scenario: Power meter only
- **WHEN** the user pairs a device that exposes only Cycling Power
- **THEN** it is shown as power only, and ERG, simulation and gears are unavailable

### Requirement: Live data decoding
The system SHALL decode FTMS Indoor Bike Data (speed, cadence, power, heart rate when present), Cycling Power Measurement (power, cadence from crank revolutions) and Heart Rate Measurement (8- and 16-bit formats), and SHALL push the latest values to the ride recorder.

#### Scenario: FTMS notification
- **WHEN** an Indoor Bike Data notification reports 32.40 km/h, 90 rpm and 250 W
- **THEN** the live values are 9.0 m/s, 90 rpm and 250 W

#### Scenario: Cadence from crank revolutions
- **WHEN** two Cycling Power notifications report 2 more crank revolutions over 1.333 s
- **THEN** cadence is 90 rpm

#### Scenario: Speed for a power-only source
- **WHEN** the source reports power but no speed
- **THEN** speed is computed from power and the rider plus bike weight on a flat road

### Requirement: Simulated trainer
The system SHALL offer a simulated trainer with the same capabilities as a controllable trainer. Its effort SHALL be the pretend rider's cadence (0–150 rpm, 0 meaning not pedalling), changed in 5 rpm steps by the HUD's effort − and + buttons and by the harder and easier keys when gears are not in use. While pedalling it SHALL report the power target it receives: the gear's target from that cadence while gears are in use, the ERG target in ERG.

#### Scenario: Riding without hardware
- **WHEN** the user selects the simulated trainer, starts a free ride and presses effort + 18 times
- **THEN** live cadence is 90 rpm, live power is the gear's target at 90 rpm, and a ride can be recorded

#### Scenario: Harder gear on the simulated trainer
- **WHEN** the simulated rider pedals at 90 rpm on the flat and shifts from gear 12 to gear 13
- **THEN** live power rises and cadence stays 90 rpm

#### Scenario: Page-turner on the simulated trainer
- **WHEN** a workout runs on the simulated trainer with ERG on and the user presses Page Up 5 times
- **THEN** the simulated cadence rises by 25 rpm

#### Scenario: ERG on the simulated trainer
- **WHEN** a workout runs with ERG on at 200 W and the simulated rider pedals at 70 rpm
- **THEN** live power is 200 W and cadence 70 rpm

### Requirement: Bluetooth availability
The system SHALL detect when the platform has no Bluetooth access (for example Firefox or Safari on the web) and SHALL say so and offer the simulated trainer instead of failing silently.

#### Scenario: Browser without Web Bluetooth
- **WHEN** the devices screen opens in a browser without Web Bluetooth
- **THEN** it explains that Chrome or Edge is needed and offers the simulated trainer

### Requirement: Connection state and last device
The system SHALL show each device's state (disconnected, connecting, connected) and kind (controllable or power only), SHALL report an unexpected disconnection during a ride without finishing the ride (the ride auto-pauses until data returns), and SHALL remember the last paired device names on the device.

#### Scenario: Trainer drops during a ride
- **WHEN** the trainer disconnects while a ride is recording
- **THEN** the ride is not finished, power becomes absent, the user is told the trainer disconnected, and the ride auto-pauses after 3 s

#### Scenario: Last device remembered
- **WHEN** the devices screen opens after a trainer was paired in a previous session
- **THEN** that trainer's name is shown with a Reconnect action

### Requirement: Desktop Bluetooth
On Windows, macOS and Linux builds, the system SHALL scan for nearby devices advertising Fitness Machine, Cycling Power or Heart Rate services, list them by name as they are found, and connect to the device the user picks. A remembered device found during a scan SHALL be connected without the user picking it again.

#### Scenario: Scan lists trainers
- **WHEN** the user presses Connect for the trainer on a desktop build and a trainer is advertising nearby
- **THEN** the trainer appears in the found list by name, and choosing it connects it as the trainer

#### Scenario: Remembered trainer
- **WHEN** the user presses Reconnect for a trainer paired in a previous session and it is advertising
- **THEN** it connects without being picked from the list

### Requirement: No adapter on desktop
When a desktop computer has no Bluetooth adapter, or the adapter cannot be used, the system SHALL say so on the devices screen and offer the simulated trainer.

#### Scenario: Adapter missing
- **WHEN** the devices screen opens on a computer without a usable Bluetooth adapter
- **THEN** it says Bluetooth isn't available and the simulated trainer can still be used

### Requirement: Android Bluetooth
On Android, the system SHALL scan for nearby devices advertising Fitness Machine, Cycling Power or Heart Rate services, list them by name, connect to the device the user picks, and exchange data with it like on the other platforms.

#### Scenario: Pairing on a tablet
- **WHEN** the user presses Connect for the trainer on Android and a trainer is advertising nearby
- **THEN** it appears in the found list, and choosing it connects it as the trainer

### Requirement: Android Bluetooth permissions
On Android, the system SHALL ask for the Bluetooth permissions it needs (nearby devices on Android 12 and later, location on older versions) before scanning. If the user refuses, it SHALL explain that Bluetooth can't be used without them and offer the simulated trainer.

#### Scenario: Permission refused
- **WHEN** the user refuses the nearby devices permission
- **THEN** the devices screen explains why Bluetooth is unavailable and the simulated trainer can still be used

### Requirement: Device cards
The devices screen SHALL show a "My devices" section with one card per slot (trainer, heart rate strap, ride controller). Each card SHALL show the device's name, a status line coloured by state, what it supports (for example "ERG and simulation supported" or "Power only"), and its action: Disconnect for a connected device, or Reconnect for a remembered one. A slot with no device SHALL read "Not connected" and point to Search; cards SHALL NOT have their own Connect button. The screen SHALL show a banner when the trainer is connected and ready. While a search runs, the nearby devices list SHALL be shown even when empty and SHALL read "Wake it by turning the pedals, then pick it from the list."

#### Scenario: Ready banner
- **WHEN** a controllable trainer connects
- **THEN** its card reads "Connected" with "ERG and simulation supported", and a banner says the trainer is ready

#### Scenario: Wake hint while scanning
- **WHEN** a search runs on a desktop or Android build and no device has been found yet
- **THEN** the nearby devices list is shown with "Wake it by turning the pedals, then pick it from the list."

#### Scenario: Empty slot
- **WHEN** no heart rate strap is connected or remembered
- **THEN** the heart rate card reads "Not connected" with no Connect button

### Requirement: Show all devices
The devices screen SHALL offer a "Show all devices" switch, saved on the device. When it is on, a search SHALL list every named nearby device, not only those advertising a service the app uses. A picked device that turns out to expose none of the app's services SHALL still be refused with a message saying what it is not.

#### Scenario: Trainer that hides its services
- **WHEN** "Show all devices" is on and a trainer advertises only its name
- **THEN** it appears in the nearby devices list as unknown, and choosing it connects it as the trainer once its services are read

#### Scenario: Not a trainer
- **WHEN** "Show all devices" is on and the user picks a device with none of the app's services
- **THEN** it is disconnected and the user is told it is not a trainer, heart rate strap or controller

#### Scenario: Switch remembered
- **WHEN** the user turns "Show all devices" on and reopens the app
- **THEN** the switch is still on

### Requirement: Trainer held by another app
When another app holds control of the connected trainer, the trainer card SHALL say "Another app holds the trainer. You ride on its power; ERG comes back when it lets go." The trainer SHALL keep counting as connected and its live data SHALL keep being recorded.

#### Scenario: Card while held
- **WHEN** a connected trainer refuses control
- **THEN** its card shows the held message instead of the ready banner, and power keeps reaching the ride

### Requirement: Power spike filter
The system SHALL ignore any power reading above 3000 W and keep the previous power value instead.

#### Scenario: Glitchy power meter
- **GIVEN** the power meter reports 240 W
- **WHEN** its next reading is 65 000 W
- **THEN** live power stays 240 W and no sample above 3000 W is recorded

### Requirement: Quiet source detection
When a connected trainer or power meter that has already sent data sends nothing for 3 seconds, the system SHALL treat its power, cadence and speed as absent until it sends again, instead of reusing its last values.

#### Scenario: Power meter stops sending
- **GIVEN** a power meter reporting 200 W
- **WHEN** it sends no notification for 3 s while still connected
- **THEN** live power and cadence are absent and the ride auto-pauses

### Requirement: Calm reconnection
After an unexpected disconnection, the system SHALL try to reconnect the same device by itself, one attempt at a time, waiting 2, 4, 8 and 16 seconds between attempts and then 30 seconds, without a message per failed attempt. It SHALL stop when the device is back, or when the user disconnects it or picks another device.

#### Scenario: Trainer sleeps and wakes
- **GIVEN** the trainer dropped and stays asleep for 2 minutes
- **WHEN** it wakes up
- **THEN** it is reconnected within 30 s, its mode and target are sent again, and the user is told it reconnected

#### Scenario: No hammering
- **WHEN** the trainer stays off for 10 minutes
- **THEN** no more than 25 connection attempts were made and no error message was shown for them

#### Scenario: User disconnects
- **WHEN** the user disconnects a device that is waiting to reconnect
- **THEN** no further attempt is made

### Requirement: Auto-connect at app start
When the app starts on a platform that does not need the rider to pick each device (desktop and Android), the system SHALL try to connect every remembered device (trainer, heart rate strap, ride controller) without any user action, whether or not it is paired in the system's Bluetooth settings. Failed attempts SHALL be retried quietly with the calm reconnection delays, and SHALL stop for a slot once the rider disconnects it or picks the simulated trainer.

#### Scenario: Paired trainer at start
- **WHEN** the app starts with a remembered trainer that is paired, and held connected, in the system's Bluetooth settings
- **THEN** the trainer connects without the rider opening the devices screen or removing it from the system

#### Scenario: Trainer switched on later
- **WHEN** the app starts while the remembered trainer is off, and it is switched on a minute later
- **THEN** it connects at a later quiet attempt and no message is shown for the failed attempts

#### Scenario: Simulated trainer chosen
- **WHEN** the rider picks the simulated trainer while the remembered trainer is still being tried
- **THEN** no further attempt is made for the trainer

### Requirement: Paired devices found by a scan
On desktop builds, a scan SHALL also list matching devices that the system already holds connected, even though they no longer advertise. A scan SHALL NOT disturb a device the app has already connected: its commands, such as ERG targets, SHALL keep reaching it.

#### Scenario: Reconnect a paired trainer
- **WHEN** the rider presses Reconnect for a remembered trainer that the system holds connected
- **THEN** it is found and connects without being removed from the system first

#### Scenario: Search while the trainer is connected
- **WHEN** the trainer is connected in ERG and the rider opens the devices screen or presses Reconnect, which starts a search
- **THEN** the next ERG target still reaches the trainer and is acknowledged, with no "Characteristic not found" error

### Requirement: Connection messages on every screen
Messages about devices SHALL be shown as notifications on whatever screen is open, not only on the devices and ride screens. A device that reconnected or a trainer that gave ERG control back SHALL be an ok notification. A device that disconnected SHALL be a warn notification. A refused device, a failed connection and a command the trainer rejected SHALL be error notifications. Quiet reconnection attempts SHALL still show nothing.

#### Scenario: Reconnected
- **WHEN** the trainer reconnects by itself while the rider is on the workouts screen
- **THEN** "<trainer> reconnected." is shown as an ok notification on the workouts screen

#### Scenario: Disconnected
- **WHEN** the heart rate strap drops during a ride
- **THEN** "<strap> disconnected." is shown as a warn notification

#### Scenario: Not a trainer
- **WHEN** the rider picks a device that exposes none of the app's services
- **THEN** the message saying what it is not is shown as an error notification

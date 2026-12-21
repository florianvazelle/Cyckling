<div align="center">

<img src="icon.svg" width="94" alt="Cyckling" />

# Cyckling

Indoor cycling, fully offline.<br/>
Connect your smart trainer, pick a workout or a climb, and ride.

<br/>

<p>
  <img alt="Godot 4.7" src="https://img.shields.io/badge/Godot-4.7-478CBF?style=flat&logo=godotengine&logoColor=white" />
  <img alt="License GPLv3" src="https://img.shields.io/badge/Code-GPLv3-C2410C?style=flat&logo=gnu&logoColor=white" />
  <img alt="Android" src="https://img.shields.io/badge/Android-supported-3DDC84?style=flat&logo=android&logoColor=white" />
  <img alt="Linux, Windows, macOS" src="https://img.shields.io/badge/Desktop-Linux%20%C2%B7%20Windows%20%C2%B7%20macOS-181717?style=flat" />
  <img alt="Web" src="https://img.shields.io/badge/Web-PWA-D9A184?style=flat" />
</p>

<a href="https://github.com/florianvazelle/Cyckling/releases/latest"><img alt="Get it on GitHub" src="docs/badges/get-it-on-github.png" height="60" /></a>
&nbsp;
<a href="https://apps.obtainium.imranr.dev/redirect?r=obtainium://add/https://github.com/florianvazelle/Cyckling"><img alt="Get it on Obtainium" src="docs/badges/get-it-on-obtainium.png" height="60" /></a>
<br/>
<a href="https://snapcraft.io/cyckling"><img alt="Get it from the Snap Store" src="docs/badges/get-it-from-the-snap-store.png" height="60" /></a>
&nbsp;
<a href="https://github.com/florianvazelle/Cyckling/releases/latest"><img alt="Download as an AppImage" src="docs/badges/download-as-an-appimage.png" height="60" /></a>
&nbsp;
<a href="#install"><img alt="Packaged for NixOS" src="docs/badges/packaged-for-nixos.png" height="60" /></a>

<sub><b>English</b> · Français in the app</sub>

<br/>

<img src="docs/screenshots/ride.jpg" width="820" alt="Riding a climb on the Chianti route: power, speed and cadence at the top, the climb's profile, the lap card with the route map, and the trainer card with the gear" />


</div>

## What it does

<table>
<tr>
<td width="50%" valign="top">

### Riding

- **Free rides** through a 3D world with your rider on the road
- **Real routes**: Alpe d'Huez, Mont Ventoux, Lac d'Annecy and Chianti
- **Climb bests** and an elevation profile with the route map
- The ride **starts on your first pedal strokes**
- **Auto-pause** and auto-resume, and **resume after a crash** where you left off
- A small **reward** for every 5 km

</td>
<td width="50%" valign="top">

### Workouts

- **22 workouts**, from Zone 2 to threshold and sweet spot
- **ERG mode** holds the target power for you
- **Import** `.zwo`, `.erg`, `.mrc` and `.fit` workouts
- A workout chart coloured by zone
- **Favourites** with a star

</td>
</tr>
<tr>
<td width="50%" valign="top">

### Devices

- **Smart trainers** over Bluetooth FTMS, with ERG and simulation
- **Power meters** (Cycling Power) and **heart rate** straps
- **Spin-down calibration**, trainer mass and max grade
- **Calm reconnection** when a trainer drops or sleeps
- **Virtual shifting** with 24 gears
- **Zwift Click** style controllers to shift, or + and − buttons
- A list of **33 supported trainers**, with what's tested
- A **demo mode** with a simulated trainer

</td>
<td width="50%" valign="top">

### Your data

- Ride **history** and a **ride report** after every ride
- Export as **.fit** (for Strava, Garmin and others) or **.gpx**
- A **ride card** image to share
- Rider **profiles**
- No account, no ads, no analytics, no network
- **Graphics presets**, dynamic resolution and an FPS counter

</td>
</tr>
</table>

## Screenshots

<table>
<tr>
<td width="50%"><img src="docs/screenshots/home.jpg" alt="Home: Ride, Workouts, Routes, History and My rider over the 3D world" /><br/><sub><b>Home</b></sub></td>
<td width="50%"><img src="docs/screenshots/ride-workout.jpg" alt="A Sweet Spot workout in progress: the target power, the current block, and the workout chart along the bottom" /><br/><sub><b>Riding a workout</b></sub></td>
</tr>
<tr>
<td width="50%"><img src="docs/screenshots/workouts.jpg" alt="Workouts: search, goal and length filters, the list with mini charts, and the selected workout's chart and blocks" /><br/><sub><b>Workouts</b></sub></td>
<td width="50%"><img src="docs/screenshots/ride-report.jpg" alt="Ride report: distance, moving time, average power and training load, then the power and heart rate chart" /><br/><sub><b>Ride report</b></sub></td>
</tr>
<tr>
<td width="50%"><img src="docs/screenshots/devices.jpg" alt="Devices: trainer, heart rate and controller tiles with Reconnect, and the Scan switch" /><br/><sub><b>Devices</b></sub></td>
<td width="50%"><img src="docs/screenshots/profile.jpg" alt="Profile: the rider's name, weights, FTP, units and language" /><br/><sub><b>Profile</b></sub></td>
</tr>
</table>

<sub>Screenshots taken in the app at 1280×720.</sub>

## Install

Builds for every platform are on the [releases page](https://github.com/florianvazelle/Cyckling/releases/latest).
On Android, the Obtainium badge above adds Cyckling to
[Obtainium](https://obtainium.imranr.dev/), which then keeps it updated.

On Linux, pick one:

```sh
# Snap: from the release's .snap file. Bluetooth access must be connected once.
sudo snap install --dangerous cyckling_*_amd64.snap
sudo snap connect cyckling:bluez

# AppImage: one file, nothing to install
chmod +x Cyckling-*-x86_64.AppImage
./Cyckling-*-x86_64.AppImage

# Nix (builds from source)
nix run github:florianvazelle/Cyckling
```

## Platforms

| Platform | Bluetooth through | Status |
|---|---|---|
| Android | `addons/cyckling_ble_android` (Kotlin plugin) | Supported |
| Linux, Windows, macOS | `native/ble` (Rust GDExtension) | Supported |
| Web | Web Bluetooth, installable as a PWA | Supported |

## Privacy

Cyckling has no accounts and never talks to a server. Your rides stay on your
device until you export them yourself.

## Building

You need [Godot 4.7.2](https://godotengine.org/download) with its export
templates. The desktop Bluetooth library needs Rust, and the Android plugin
needs JDK 17 and the Android SDK.

```sh
# Desktop Bluetooth library (copy the result into bin/)
cd native/ble && cargo build --release && cd ../..

# Android Bluetooth plugin
cd native/android-ble && ./gradlew assembleRelease && cd ../..

# Tests
godot --headless --import
godot --headless -s tests/run_tests.gd

# Export, for example
godot --headless --export-release Linux build/linux/cyckling.x86_64
```

The presets are `Web`, `Linux`, `Windows`, `macOS` and `Android`.
[`.github/workflows/build.yml`](.github/workflows/build.yml) builds all of
them on every push.

## Contributing

Bug reports, ideas and pull requests are welcome. For anything big, open an
issue first.
[`openspec/`](openspec/) holds the change proposals.

To translate, add a column to
[`assets/i18n/strings.csv`](assets/i18n/strings.csv).

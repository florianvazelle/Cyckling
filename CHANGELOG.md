# Changelog

## [0.3.0] - 2026-12-25

### Added
- Route editor: draw your own route on the real roads of a map pack, with its
  distance, climbing and elevation profile. Not on the web. Map packs built
  before this version still give the terrain, but must be rebuilt to draw on.
- A ready-made France map pack, attached to each release.
- German, Spanish, Italian, Portuguese and Dutch.
- User guide button on Home.

### Changed
- Results and trainer messages now show as notifications on every screen.
- Controls have names for screen readers, and text has more contrast.
- Builds are about 30 MB smaller.
- On computers, the two halves of a Zwift Click v2 are listed as left and right.

### Fixed
- A ride could fail to save when the history held an unreadable date.
- Time spent stopped before holding Finish no longer counts in the ride.
- On computers, a device search could fail when another was still running.

## [0.2.1] - 2026-12-23

### Changed
- The rider button on Home is now a square tile in the rider's colour, like
  the "Who's riding?" tiles.

## [0.2.0] - 2026-12-23

### Changed
- Cyckling is now Roulibrr, with a new "R" icon. On Android it is a new app:
  uninstall Cyckling, then install Roulibrr (rides saved on the phone are not
  carried over). In Obtainium, add the app again from the renamed repository.
- Virtual shifting is on by default; workouts can switch ERG off.

### Added
- Offline map packs with real terrain around routes.
- Workout editor to build and edit your own workouts.
- Free ride blocks in library workouts.
- Grade readout on the lap card in free and route rides.
- Workout name on the loading screen.
- F3 debug view.

### Removed
- The cookie reward at the end of rides.

## [0.1.2] - 2026-12-19

### Changed
- The Android APK is now signed with a permanent release key, so later versions
  install as updates. If you installed 0.1.0 or 0.1.1, uninstall it once first.

### Added
- Install and update on Android with Obtainium.

## [0.1.1] - 2026-12-19

### Added
- First-run tour, and auto-connect to the paired trainer.
- Loading screen when opening a ride.

### Changed
- Reworked UI screens and ride HUD.

### Fixed
- ERG commands failing after a Bluetooth search.

## [0.1.0]

- First release.

[0.3.0]: https://github.com/florianvazelle/Roulibrr/compare/0.2.1...0.3.0
[0.2.1]: https://github.com/florianvazelle/Roulibrr/compare/0.2.0...0.2.1
[0.2.0]: https://github.com/florianvazelle/Roulibrr/compare/0.1.2...0.2.0
[0.1.2]: https://github.com/florianvazelle/Roulibrr/compare/0.1.1...0.1.2
[0.1.1]: https://github.com/florianvazelle/Roulibrr/compare/0.1.0...0.1.1
[0.1.0]: https://github.com/florianvazelle/Roulibrr/releases/tag/0.1.0

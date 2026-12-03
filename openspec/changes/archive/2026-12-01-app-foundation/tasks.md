# Tasks

## 1. Project setup

- [x] 1.1 Add a web export preset (PWA enabled, single-threaded) and a Linux desktop preset; verify `godot --headless --export-release` produces a web build that loads in Chrome
- [x] 1.2 Create the headless test runner `tests/run_tests.gd` with a trivial passing assert; verify `godot --headless -s tests/run_tests.gd` exits 0, and exits non-zero when an assert fails
- [x] 1.3 Create the main menu scene (Ride, Profile, History) as the main scene; verify it opens on launch on desktop and web

## 2. Rider profile

- [x] 2.1 Implement the `Profile` autoload: defaults, range validation, load/save `user://profile.json`, reset with a message on corrupt data; verify with tests for defaults, out-of-range FTP rejection, clearing max HR, and a corrupt file
- [x] 2.2 Build the profile screen with metric/imperial display (stored values stay metric); verify 75 kg shows as 165.3 lb in imperial and the values survive an app restart
- [x] 2.3 On web, request persistent storage at startup; verify in Chrome that after a reload, the profile is restored

## 3. Ride recording

- [x] 3.1 Implement the `Recorder` autoload: `set_values`, 1 Hz sampling with latest values, distance integration, absent values stored as null; verify with tests for 600 samples in 10 min with no HR, and a 4 Hz input producing one sample per second
- [x] 3.2 Add pause/resume (no samples while paused, moving vs elapsed time) and laps (manual, default single lap); verify with tests for the 20 min + 5 min pause case and a lap at 10 min of 30
- [x] 3.3 Compute summary metrics (avg/max power, cadence, HR, NP, IF, TSS, FTP copied at start; unavailable under 30 s); verify with tests for the steady 200 W hour = NP 200 / IF 1.00 / TSS 100 case and the under-30 s case
- [x] 3.4 Persist rides (`rides/index.json` + `rides/<id>.json`), append `rides/current.jsonl` every 10 s, and offer recovery on launch; verify with a test that writes a partial `current.jsonl`, then checks it is recovered into the history and the file removed
- [x] 3.5 Build the minimal ride screen with the keyboard power source (up/down ±10 W, 90 rpm, flat-road speed) and Start/Pause/Lap/Finish/Discard; verify by riding 2 minutes on desktop and seeing live numbers and a finished ride summary
- [x] 3.6 Build the history screen (newest first, date/duration/distance/avg power/TSS, delete with confirmation, unreadable rides deletable only); verify that cancelling delete keeps the ride and the list survives a restart

## 4. FIT export

- [x] 4.1 Implement the FIT writer: header with CRC, definition/data messages, FIT CRC-16, FIT epoch timestamps, invalid values for absent fields, semicircle positions; verify with tests for the CRC on a known byte sequence and the header bytes
- [x] 4.2 Write `file_id`, `device_info`, `event` (pauses), `record`, `lap`, `session` (cycling / virtual_activity, FTP), `activity` for a saved ride; verify that FitCSVTool decodes a 2-minute ride with no errors and reports the right duration, distance, average power and lap count
- [x] 4.3 Add Export to the ride summary and history: name `ride-YYYY-MM-DD-HHMM.fit`, web download, native save dialog on desktop (cancel = no-op), error message on failure, hidden on Android; verify a download in Chrome and a saved file on Linux, both with the network off

## 5. Integration check

- [x] 5.1 On the web build in Chrome, set the profile, ride 5 minutes with one pause and one lap, export, reload the page; verify the profile and ride are still there and the `.fit` uploads to intervals.icu and Strava as a virtual ride with matching duration, distance and average power

## Workflow follow-up

- Archive the change after task 5.1 passes.
- Next change: `trainer-connection` (turns the keyboard source into the simulated trainer backend, adds FTMS + Cycling Power over Web Bluetooth).

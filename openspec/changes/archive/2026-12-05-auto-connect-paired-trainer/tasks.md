# Tasks

## 1. Desktop library

- [x] 1.1 Scan also reports matching devices BlueZ holds connected; Connect falls back to `adapter.peripherals()` by id (verify: `cargo build --release` succeeds, copied into `bin/`)

## 2. Trainer service

- [x] 2.1 `connect_remembered()` seeds quiet start-up attempts and one search, called deferred from `_ready` only when a main scene runs (verify: test below)
- [x] 2.2 `use_simulated`, `disconnect_kind` and `_on_connected` cancel pending attempts of their slot; no "reconnected" message for start-up connects (verify: test below)

## 3. Verification

- [x] 3.1 `test_remembered_connect_at_start` in `tests/test_trainer.gd` with the fake backend (verify: `just test`, no FAIL in the log)
- [ ] 3.2 Rider checks with the real, paired trainer: it connects at app start without removing it from the system

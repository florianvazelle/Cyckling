# Tasks

## 1. Routes

- [x] 1.1 Implement `Route` (GPX parse, missing elevation, resample 10 m, smoothing, grade clamp, ascent, projection, lookups by distance); verify with unit tests for the 1 km / 100 m climb, a GPX without elevation, partial elevation, and a file without points
- [x] 1.2 Bundle 4 BRouter routes in `data/routes` with credit, and implement `RouteLibrary` (bundled + imported in `user://routes`, delete); verify with unit tests that bundled routes load with distance and climbing and an import survives a reload

## 2. Physics and export

- [x] 2.1 Add `RidePhysics.step`; verify with unit tests that 200 W at 8 % settles below half the flat speed and 0→300 W accelerates over several seconds
- [x] 2.2 Implement `GpxWriter` and the format option in `ActivityExport` (.gpx name, only for rides with positions); verify with unit tests that the GPX parses back with one point per sample and the file name ends in .gpx

## 3. World and screens

- [x] 3.1 Build the Blender models (`tools/make_models.py`) and the `FreeRideWorld` scene (chunked road and ground, props, rider, camera, sky, physics, simulation grade, recording positions, route end); verify with a headless run without script errors
- [x] 3.2 Add the routes screen (list, credit, import on desktop and web, delete) and the ride screen route panel (done/left, grade, altitude, elevation profile, GPX export); verify all screens load without script errors
- [x] 3.3 Drive a free ride on desktop with the simulated trainer on Alpe d'Huez: check the grade sent to the trainer, screenshots of the world, and that the exported FIT has positions and the GPX is valid; and load the free ride in the web build in Chromium

## Workflow follow-up

- Feeling the gradient on a real trainer needs a person and hardware, so it is left out of the automated run.
- Sync specs (new route-library and free-ride, plus the activity-export addition) and archive after the tasks pass.

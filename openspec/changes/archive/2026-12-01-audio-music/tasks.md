# Tasks

## 1. Assets

- [x] 1.1 Write `tools/make_audio.py` (nota MCP: tracks from presets, notes, render, cleanup) and render the menu theme, ride theme, ambient bed and the three cues; convert to Ogg in `assets/audio`; verify the files exist with the expected lengths and pass a loudness check with the audio analyzer

## 2. Playback

- [x] 2.1 Implement the `Audio` autoload (buses, settings file, mute, music themes, cues with ducking, wind generator, ambient bed, workout watching); verify with unit tests for volumes kept across reload, mute, countdown at 3-2-1 then the effort cue, no effort cue for easy blocks, completion cue, wind silent at 0 and louder with speed, and ducking
- [x] 2.2 Hook it into the menus, ride screen, workout player and free ride, and add the volume sliders and mute to the profile screen; verify all screens load without script errors and a short workout run plays the cues (cue log from a driven run)

## Workflow follow-up

- Judging the mix by ear needs a person, so it is left out of the automated run.
- Sync specs and archive after the tasks pass.

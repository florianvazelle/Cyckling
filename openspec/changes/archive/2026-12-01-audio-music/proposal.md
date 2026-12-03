# Proposal

## Why

Riders on a trainer look away from the screen, sweat, and wear headphones. Sound cues tell them an interval is starting without having to look. Music and ambient sound make long sessions easier to sit through.

## What Changes

- Workout cues: countdown before each block, start/end of hard efforts, workout complete.
- Free ride ambient sound: a countryside bed and wind noise that follows speed.
- Menu and riding music produced with nota and exported as `.ogg`, with looping.
- Separate volume settings for music, ambient and cues, stored on the device, plus a mute toggle. Music ducks under cues.
- Out of scope: playing the user's own music or streaming services, voice coaching.

## Capabilities

### New Capabilities
- `audio`: sound cues, ambient sound, music, and their volume settings.

### Modified Capabilities
- None (cue triggers attach to `workout-player` and `free-ride` events without changing their requirements).

## Dependencies

- **Depends on:** `structured-workouts` (block events for cues), `free-ride` (speed and setting for ambient sound). Both, and their dependencies, must be done first.
- **Unlocks:** nothing. This is the last change on the roadmap.

## Impact

- Audio assets produced with nota and checked with the audio-analyzer MCP (loudness, looping).
- Web export audio needs a user gesture before playback starts, so music starts after the first interaction.

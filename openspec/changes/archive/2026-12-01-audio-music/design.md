# Design

## Context

Workouts (`WorkoutPlayer` with block events) and free ride (`FreeRideWorld` with speed) exist. nota is a DAW driven through its MCP server. Godot plays Ogg Vorbis natively on every platform, including the web. See proposal.md for motivation and the spec for behavior.

## Goals / Non-Goals

**Goals:**
- Music and cues authored in nota, kept as source scripts so they can be re-rendered.
- One `Audio` autoload owning buses, settings, music, cues and ambient sound.

**Non-Goals:**
- The user's own music, voice coaching, per-route ambient sets.

## Decisions

### Authoring in nota
`tools/make_audio.py` drives nota's MCP server (JSON-RPC over HTTP): it sets the tempo, adds instrument tracks from factory presets (pads, bass, plucks, a drum kit), writes MIDI notes, renders each piece with `export_master`, then removes the tracks it added and restores the tempo. Pieces:
- `menu_theme`: 84 BPM, D major, warm pad + electric piano arpeggio + sub bass, 16 bars.
- `ride_theme`: 118 BPM, A minor, drums + rubber bass + pluck lead, 16 bars.
- `ambient_bed`: soft glass-pad drone for the countryside.
- Cues: `cue_countdown` (short bell), `cue_effort` (rising two notes), `cue_complete` (four-note arpeggio).
WAV renders are converted to Ogg Vorbis with ffmpeg, then checked with the audio analyzer (loudness, length).

### Wind noise is generated, not rendered
Wind follows speed continuously, so `Audio` feeds an `AudioStreamGenerator` with low-passed noise whose amplitude is `clamp(speed / 14, 0, 1)^1.5`. No asset, and it's exactly silent at 0.

### Buses and settings
At startup `Audio` creates the buses Music, Ambient and Cues (children of Master), and applies volumes from `user://audio.json` (`{music, ambient, cues, mute}`, defaults 0.6/0.6/0.9/false) with `linear_to_db`. Mute mutes Master. Ducking tweens the Music bus down 10 dB for the cue's length plus 0.15 s.

### Hooks
- Menus call `Audio.play_music("menu")`, the ride screen calls `play_music("ride")`. Starting the theme that's already playing does nothing, so changing screens doesn't restart it.
- `Audio.watch_workout(player)` connects to `Recorder.ticked` for the countdown (block time left 3, 2, 1 with a next block), to `block_changed` for the effort cue (block above 100 %), and to `completed`.
- `FreeRideWorld` calls `Audio.set_ambient(true)` on ready, `set_ambient(false)` on exit, and `Audio.set_speed(speed)` each frame.
- The volume sliders and mute switch are on the profile screen.

### Web
Browsers start audio only after a user gesture. Godot's web export resumes its audio context on the first input, and every sound here starts after a click.

## Risks / Trade-offs

- [nota's state is the open project] → The script only touches the tracks it adds, removes them afterwards, and restores the tempo. It refuses to run if the project has unsaved changes.
- [Loop seams in rendered music] → Pieces are whole bars at a fixed tempo. Reverb tails are cut at the loop point, which is accepted for background music.

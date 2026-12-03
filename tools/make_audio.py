"""Renders the game's music and cues with nota through its MCP server, then converts them to Ogg Vorbis.

Run with nota open on a project without unsaved changes:
    python3 tools/make_audio.py assets/audio
The script only touches the tracks it adds: each piece is built, rendered, then its tracks are removed,
and the tempo is restored at the end.
"""
import json
import os
import subprocess
import sys
import tempfile
import urllib.request

NOTA = "http://127.0.0.1:3900/"
_created = []  # tracks added for the piece being built; removed even if building fails


def call(tool, **arguments):
    body = {"jsonrpc": "2.0", "id": 1, "method": "tools/call", "params": {"name": tool, "arguments": arguments}}
    request = urllib.request.Request(NOTA, data=json.dumps(body).encode(),
                                     headers={"Content-Type": "application/json", "Accept": "application/json,text/event-stream"})
    with urllib.request.urlopen(request, timeout=600) as response:
        for line in response.read().decode().splitlines():
            if line.startswith("data: "):
                result = json.loads(line[6:])
                if "error" in result or result["result"].get("isError"):
                    raise RuntimeError(f"{tool} failed: {line[6:][:400]}")
                text = "\n".join(c.get("text", "") for c in result["result"].get("content", []))
                try:
                    return json.loads(text)
                except json.JSONDecodeError:
                    return text
    raise RuntimeError(f"{tool}: no response")


def notes(pattern):
    """[(pitch, start, length, velocity)] -> nota note objects."""
    return [{"pitch": p, "start": s, "length": l, "velocity": v} for p, s, l, v in pattern]


def instrument(preset, clip_beats, pattern, volume=0.8, reverb=0.0):
    result = call("apply_factory_preset", id=preset, targetTrackId=-1)
    track = result["trackId"] if isinstance(result, dict) else int(result)
    _created.append(track)
    clip = call("add_midi_clip", trackId=track, startBeat=0, lengthBeats=clip_beats)
    clip = clip["clipIndex"] if isinstance(clip, dict) else int(clip)
    call("add_notes", trackId=track, clipIndex=clip, notes=notes(pattern))
    call("set_track_volume", trackId=track, volume=volume)
    if reverb:
        call("set_send", trackId=track, returnBus=0, level=reverb)
    return track


def drums(kit, clip_beats, pattern, volume=0.8):
    result = call("add_drum_kit_track", kitId=kit)
    track = result["trackId"] if isinstance(result, dict) else int(result)
    _created.append(track)
    clip = call("add_midi_clip", trackId=track, startBeat=0, lengthBeats=clip_beats)
    clip = clip["clipIndex"] if isinstance(clip, dict) else int(clip)
    call("add_notes", trackId=track, clipIndex=clip, notes=notes(pattern))
    call("set_track_volume", trackId=track, volume=volume)
    return track


def render(name, bpm, beats, build, out_dir, work_dir, loudness=-18):
    call("set_tempo", bpm=bpm)
    try:
        build()
        wav = os.path.join(work_dir, name + ".wav")
        call("export_master", path=wav, totalBeats=beats, bitDepth="pcm16", format="wav")
    finally:
        while _created:
            call("remove_track", trackId=_created.pop())
    ogg = os.path.join(out_dir, name + ".ogg")
    # Music to -18 LUFS, cues a little louder so they cut through it.
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-af", f"loudnorm=I={loudness}:TP=-1.5", "-ar", "48000",
                    "-c:a", "libvorbis", "-q:a", "5", ogg], check=True)
    print("rendered", ogg)


def chord(root, quality):
    """Triad as MIDI pitches; quality is 'maj' or 'min'."""
    third = 4 if quality == "maj" else 3
    return [root, root + third, root + 7]


def menu_theme():
    # D major, 16 bars of 4 beats: D - Bm - G - A, two bars each, twice.
    progression = [(62, "maj"), (59, "min"), (55, "maj"), (57, "maj")] * 2
    pad, keys, bass = [], [], []
    for i, (root, quality) in enumerate(progression):
        start = i * 8
        for p in chord(root, quality):
            pad.append((p, start, 8, 0.55))
        arp = chord(root + 12, quality) + [root + 24]
        for step in range(16):  # eighth notes over two bars
            keys.append((arp[step % 4], start + step * 0.5, 0.45, 0.45 + 0.1 * (step % 2 == 0)))
        bass.append((root - 24, start, 3.5, 0.7))
        bass.append((root - 24, start + 4, 3.5, 0.6))
    return [instrument("synth/Warm Pad", 64, pad, 0.55, reverb=0.35),
            instrument("synth/Electric Piano", 64, keys, 0.8, reverb=0.25),
            instrument("synth/Sub Bass", 64, bass, 0.3)]


def ride_theme():
    # A minor, 16 bars: Am - F - C - G, one bar each, four times.
    progression = [(57, "min"), (53, "maj"), (48, "maj"), (55, "maj")] * 4
    beat, bass, lead = [], [], []
    for bar in range(16):
        start = bar * 4
        for b in range(4):
            beat.append((36, start + b, 0.25, 0.9))  # kick on every beat
            beat.append((42, start + b + 0.5, 0.2, 0.55))  # off-beat hat
        beat.append((38, start + 1, 0.25, 0.8))
        beat.append((38, start + 3, 0.25, 0.8))
        root, quality = progression[bar]
        for step in range(8):
            bass.append((root - 12 - (12 if root > 52 else 0), start + step * 0.5, 0.4, 0.75 if step % 2 == 0 else 0.6))
        if bar >= 4:  # the lead comes in after four bars
            tones = chord(root + 12, quality)
            for step, p in enumerate([tones[0], tones[1], tones[2], tones[1], tones[2] + 5, tones[2], tones[1], tones[0]]):
                lead.append((p, start + step * 0.5, 0.35, 0.5))
    return [drums("kompakt", 64, beat, 0.75),
            instrument("synth/Rubber Bass", 64, bass, 0.35),
            instrument("synth/Soft Pluck", 64, lead, 0.9, reverb=0.3)]


def ambient_bed():
    # Slow open fifths in D, 16 bars, very soft.
    pad = []
    for i, root in enumerate([50, 55, 52, 57]):
        for p in (root, root + 7, root + 12):
            pad.append((p, i * 16, 16, 0.35))
    return [instrument("synth/Glass Pad", 64, pad, 0.45, reverb=0.5)]


def cue_countdown():
    return [instrument("synth/Glass Bell", 4, [(81, 0, 0.3, 0.8)], 0.8)]


def cue_effort():
    return [instrument("synth/Bright Lead", 4, [(76, 0, 0.25, 0.85), (81, 0.25, 0.5, 0.9)], 0.75)]


def cue_complete():
    return [instrument("synth/Bright Lead", 8, [(72, 0, 0.3, 0.8), (76, 0.3, 0.3, 0.8), (79, 0.6, 0.3, 0.85), (84, 0.9, 1.2, 0.9)], 0.75,
                       reverb=0.3)]


def main(out_dir):
    overview = call("get_overview")
    versions = call("list_versions")
    if isinstance(versions, dict) and versions.get("unsavedChanges"):
        sys.exit("nota has unsaved changes; save or close that project first.")
    tempo = overview["bpm"]
    os.makedirs(out_dir, exist_ok=True)
    with tempfile.TemporaryDirectory() as work_dir:
        try:
            render("menu_theme", 84, 64, menu_theme, out_dir, work_dir)
            render("ride_theme", 118, 64, ride_theme, out_dir, work_dir)
            render("ambient_bed", 60, 64, ambient_bed, out_dir, work_dir)
            render("cue_countdown", 120, 1, cue_countdown, out_dir, work_dir, loudness=-16)
            render("cue_effort", 120, 2, cue_effort, out_dir, work_dir, loudness=-16)
            render("cue_complete", 120, 5, cue_complete, out_dir, work_dir, loudness=-16)
        finally:
            call("set_tempo", bpm=tempo)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "assets/audio")

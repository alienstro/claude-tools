#!/usr/bin/env python3
"""Make one Fish Audio voice file for each scene, then write the scene timing.

Usage: python3 voice.py <project-dir> [--only N]
Reads <project-dir>/assets/voice/lines.txt: one scene for each line, in spoken words.
Writes assets/voice/s<N>.mp3 and assets/voice/timing.json.
The key and the voice come from FISH_API_KEY and FISH_VOICE_ID. The model is always s3-pro-free.
"""
import json
import os
import subprocess
import sys
import urllib.error
import urllib.request

MODEL = "s3-pro-free"  # free model only: the owner's rule
LEAD, TAIL = 0.4, 0.8  # seconds of silence before and after each scene's voice


def duration(path):
    out = subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path])
    return float(out.decode().strip())


def speak(text, out_path, key, voice):
    body = json.dumps({"text": text, "reference_id": voice, "format": "mp3"}).encode()
    req = urllib.request.Request("https://api.fish.audio/v1/tts", data=body, method="POST", headers={
        "Authorization": f"Bearer {key}", "Content-Type": "application/json", "model": MODEL})
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            data = r.read()
    except urllib.error.HTTPError as e:
        sys.exit(f"Fish Audio refused {out_path}: HTTP {e.code} {e.read()[:200]!r}")
    if len(data) < 1000:
        sys.exit(f"Fish Audio returned {len(data)} bytes for {out_path}: {data[:200]!r}")
    open(out_path, "wb").write(data)


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    voice_dir = os.path.join(os.path.abspath(sys.argv[1]), "assets", "voice")
    only = int(sys.argv[sys.argv.index("--only") + 1]) if "--only" in sys.argv else None
    key, voice = os.environ.get("FISH_API_KEY"), os.environ.get("FISH_VOICE_ID")
    if not key or not voice:
        sys.exit("Set FISH_API_KEY and FISH_VOICE_ID in ~/.zshrc, then run: source ~/.zshrc")
    lines = [l.strip() for l in open(os.path.join(voice_dir, "lines.txt")) if l.strip()]
    for i, text in enumerate(lines, 1):
        if only is None or only == i:
            speak(text, os.path.join(voice_dir, f"s{i}.mp3"), key, voice)
    scenes, t = [], 0.0
    for i in range(1, len(lines) + 1):
        d = duration(os.path.join(voice_dir, f"s{i}.mp3"))
        dur = round(LEAD + d + TAIL, 2)
        scenes.append({"id": f"s{i}", "start": round(t, 2), "dur": dur, "voiceStart": round(t + LEAD, 2), "voiceDur": round(d, 3)})
        t += dur
    json.dump({"scenes": scenes, "total": round(t, 2)}, open(os.path.join(voice_dir, "timing.json"), "w"), indent=1)
    for s in scenes:
        print(f'{s["id"]}: voice {s["voiceDur"]:.1f}s, scene {s["start"]:.2f}-{s["start"] + s["dur"]:.2f}s')
    print(f"total {round(t, 2)}s")


if __name__ == "__main__":
    main()

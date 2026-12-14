#!/usr/bin/env python3
"""Write index.html, the scene files and the captions file from the voice timing and scenes.py.

Run again after you record a new voice file: scene times and caption times follow the audio.
"""
import json
import os
import re

ROOT = os.path.dirname(os.path.abspath(__file__))
VOICE = os.path.join(ROOT, "assets", "voice")
LEAD = 0.4  # seconds of silence before the voice in each scene

timing = json.load(open(os.path.join(VOICE, "timing.json")))
SCENES = timing["scenes"]
TOTAL = timing["total"]
WORDS = [json.load(open(os.path.join(VOICE, f"s{i}.words.json"))) for i in range(1, len(SCENES) + 1)]

# Per-video names and joins; scenes.py may replace them.
NAMES = {}
JOIN = []


def display_words(si, ws):
    out, j = [], 0
    while j < len(ws):
        for sc, seq, word in JOIN:
            if sc == si + 1 and [w["text"] for w in ws[j:j + len(seq)]] == seq:
                out.append({"text": word, "start": ws[j]["start"], "end": ws[j + len(seq) - 1]["end"]})
                j += len(seq)
                break
        else:
            w = ws[j]
            out.append({"text": NAMES.get(w["text"], w["text"]), "start": w["start"], "end": w["end"]})
            j += 1
    return out


def at(scene_no, word, nth=1):
    """Scene-local time (with the lead) of the nth word that starts with `word`."""
    seen = 0
    for w in WORDS[scene_no - 1]:
        if w["text"].strip(".,?!:").lower() == word.lower():
            seen += 1
            if seen == nth:
                return round(w["start"] + LEAD, 2)
    raise KeyError(f"s{scene_no}: {word} #{nth}")


BASE_CSS = """
#root { position: absolute; inset: 0; background-color: #EEF1EA;
  background-image: linear-gradient(rgba(27,31,26,.05) 1px, transparent 1px),
                    linear-gradient(90deg, rgba(27,31,26,.05) 1px, transparent 1px);
  background-size: 48px 48px; font-family: Inter; color: #1B1F1A; overflow: hidden; }
.h { position: absolute; font-family: 'Archivo Black'; font-size: 88px; letter-spacing: -0.02em; line-height: 1.02; }
.b { font-family: Inter; font-weight: 700; font-size: 40px; }
.sheet { position: absolute; background: #fff; box-shadow: 0 14px 32px rgba(0,0,0,.14); }
.mono { font-family: 'JetBrains Mono'; }
.term { position: absolute; background: #16181A; border-radius: 14px; box-shadow: 0 18px 40px rgba(0,0,0,.25); overflow: hidden; }
.term .bar { height: 52px; background: #2A2D31; display: flex; align-items: center; gap: 12px; padding-left: 22px; }
.term .bar i { width: 16px; height: 16px; border-radius: 50%; display: block; }
.term .body { padding: 34px 40px; font-family: 'JetBrains Mono'; font-size: 36px; color: #E8EAE6; line-height: 1.6; }
.ok { color: #3BB273; } .warnc { color: #E8B931; }
.stamp { position: absolute; font-family: 'Archivo Black'; border: 8px solid; padding: 6px 26px; letter-spacing: .04em; }
.tag { position: absolute; font-weight: 700; font-size: 36px; padding: 6px 16px; border: 3px solid #1B1F1A; background: #fff; }
.accent { color: #D4450C; }
"""


def scene(no, css, html, js):
    sid = f"s{no}"
    return f"""<template>
  <style>{BASE_CSS}{css}</style>
  <div id="root" data-composition-id="{sid}" data-width="1920" data-height="1080">
{html}
  </div>
  <script>
    const tl = gsap.timeline({{ paused: true }});
    const IN = {{ opacity: 1, y: 0, duration: 0.5, ease: "power3.out" }};
    const appear = (sel, t, dy = 24) => tl.fromTo(sel, {{ opacity: 0, y: dy }}, IN, t);
    const stamp = (sel, t, rot = -8) => tl.fromTo(sel, {{ opacity: 0, scale: 1.6, rotation: rot }}, {{ opacity: 1, scale: 1, rotation: rot, duration: 0.25, ease: "back.out(2)" }}, t);
    const type = (sel, t, n) => tl.fromTo(sel, {{ clipPath: "inset(0 100% 0 0)" }}, {{ clipPath: "inset(0 0% 0 0)", duration: n * 0.04, ease: "steps(" + n + ")" }}, t);
{js}
    window.__timelines["{sid}"] = tl;
  </script>
</template>
"""


TERM_BAR = '<div class="bar"><i style="background:#FF5F57"></i><i style="background:#FEBC2E"></i><i style="background:#28C840"></i></div>'

# The video's own scenes: scenes.py defines SCENE_BODIES (one scene() call per voice file)
# and may set NAMES and JOIN for caption spelling.
exec(open(os.path.join(ROOT, "scenes.py")).read())
assert len(SCENE_BODIES) == len(SCENES), f"{len(SCENE_BODIES)} scenes for {len(SCENES)} voice files"

# ---------- captions ----------
groups = []
for si, ws in enumerate(WORDS):
    base = SCENES[si]["start"] + LEAD
    cur = []
    ws = display_words(si, ws)
    for j, w in enumerate(ws):
        t = w["text"]
        cur.append({"text": t, "start": base + w["start"], "end": base + w["end"]})
        nxt = ws[j + 1]["start"] if j + 1 < len(ws) else None
        brk = re.search(r"[.?!,:]$", t) and len(cur) >= 3 or len(cur) >= 6 or nxt is None or (nxt - w["end"] >= 0.15 and len(cur) >= 3)
        if re.search(r"[.?!]$", t):
            brk = True
        if brk:
            groups.append(cur)
            cur = []
    if cur:
        groups.append(cur)

cap_html, cap_js = "", ""
for gi, g in enumerate(groups):
    s = round(g[0]["start"] - 0.05, 2)
    e = round(max(g[-1]["end"], g[-1]["start"] + 0.3) + 0.15, 2)
    if gi + 1 < len(groups):
        e = min(e, round(groups[gi + 1][0]["start"] - 0.06, 2))
    text = " ".join(x["text"] for x in g)
    cap_html += f'    <div id="cap-{gi}" class="cap">{text}</div>\n'
    cap_js += (f'    tl.fromTo("#cap-{gi}", {{ opacity: 0 }}, {{ opacity: 1, duration: 0.1 }}, {s});\n'
               f'    tl.to("#cap-{gi}", {{ opacity: 0, duration: 0.1 }}, {round(e - 0.1, 2)});\n'
               f'    tl.set("#cap-{gi}", {{ opacity: 0, visibility: "hidden" }}, {e});\n')

captions = f"""<template>
  <style>
    #root {{ position: absolute; inset: 0; }}
    .cap {{ position: absolute; left: 0; right: 0; bottom: 100px; text-align: center; font-family: Inter; font-weight: 700;
            font-size: 52px; color: #1B1F1A; opacity: 0; }}
  </style>
  <div id="root" data-composition-id="captions" data-width="1920" data-height="1080">
{cap_html}  </div>
  <script>
    const tl = gsap.timeline({{ paused: true }});
{cap_js}    window.__timelines["captions"] = tl;
  </script>
</template>
"""

# ---------- index ----------
hosts, audio = "", ""
for i, s in enumerate(SCENES, 1):
    hosts += (f'      <div id="s{i}" data-composition-id="s{i}" data-composition-src="compositions/s{i}.html" '
              f'data-start="{s["start"]}" data-duration="{s["dur"]}" data-track-index="0" data-track-kind="graphics" '
              f'data-width="1920" data-height="1080"></div>\n')
    audio += (f'      <audio id="vo{i}" class="clip" src="assets/voice/s{i}.mp3" data-start="{s["voiceStart"]}" '
              f'data-duration="{s["voiceDur"]}" data-track-index="2" data-volume="1"></audio>\n')

index = f"""<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=1920, height=1080" />
    <script src="https://cdn.jsdelivr.net/npm/gsap@3.15.0/dist/gsap.min.js"></script>
    <style>
      * {{ margin: 0; padding: 0; box-sizing: border-box; }}
      html, body {{ margin: 0; width: 1920px; height: 1080px; overflow: hidden; background: #EEF1EA; }}
    </style>
  </head>
  <body>
    <div id="root" data-composition-id="main" data-start="0" data-duration="{TOTAL}" data-width="1920" data-height="1080">
{hosts}      <div id="captions" data-composition-id="captions" data-composition-src="compositions/captions.html" data-start="0" data-duration="{TOTAL}" data-track-index="1" data-track-kind="captions" data-width="1920" data-height="1080" style="z-index:10"></div>
{audio}    </div>
    <script>
      window.__timelines = window.__timelines || {{}};
      window.__timelines["main"] = gsap.timeline({{ paused: true }});
    </script>
  </body>
</html>
"""

os.makedirs(os.path.join(ROOT, "compositions"), exist_ok=True)
for i, body in enumerate(SCENE_BODIES, 1):
    open(os.path.join(ROOT, "compositions", f"s{i}.html"), "w").write(body)
open(os.path.join(ROOT, "compositions", "captions.html"), "w").write(captions)
open(os.path.join(ROOT, "index.html"), "w").write(index)
print(f"wrote {len(SCENE_BODIES)} scenes, {len(groups)} caption groups, {TOTAL}s")

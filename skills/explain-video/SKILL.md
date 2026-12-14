---
name: explain-video
description: "Use when the user wants a topic, a code path, a PR, a doc or a decision explained as a narrated video with captions, in simple words, with their own Fish Audio voice. Triggers on /explain-video, 'explain this as a video', 'make a video that explains', 'video with voice'. For a quick one-page answer, use archify instead."
---

# Explain video

Make an explainer video that is as long as the content needs: simple words, one idea for each scene, a Fish Audio voice and captions.
There is no fixed length and no fixed number of scenes. A small fix can take 1 minute; a full system or a long doc can take 10 minutes or more.
The engine is HyperFrames. This skill adds the voice, the timing and a tested template.

## Rules

- Use the Fish Audio model `s3-pro-free` only. It is free and has no limit. Never use a paid model, Kokoro or a HeyGen voice.
- Read the key and the voice from `FISH_API_KEY` and `FISH_VOICE_ID`. Never print them, and never write them to a file.
- Make each video in its own folder `$EXPLAIN_VIDEO_DIR/<slug>/`, never inside a code repository.
  `EXPLAIN_VIDEO_DIR` comes from the shell. If it is not set, use `~/videos`.
- Write in simple English for a person who does not code. Keep each scene to about 20–35 spoken words.
- No music and no sound effects, unless the user asks for them.
- Do not send the HyperFrames usage note (`events`), unless the user agrees.
- Monitor each long command (render, transcribe) every 3 minutes, as the user's global rules say.

## Steps

1. **Load `/hyperframes`.** Follow its contract, its check and its review. This skill does not replace it.
2. **Get the facts.** Read the code, the PR or the doc that the topic names. Each claim on screen must trace to a source. Do not invent numbers.
3. **Make the project.**
   ```bash
   V="${EXPLAIN_VIDEO_DIR:-$HOME/videos}"; mkdir -p "$V" && cd "$V"
   node ~/.claude/skills/hyperframes/scripts/plugin-cli.mjs init <slug> --skip-skills --skill=hyperframes
   mkdir -p <slug>/assets/voice
   cp ~/.claude/skills/explain-video/templates/build.py <slug>/
   ```
4. **Write the script** in `assets/voice/lines.txt`: one scene for each line.
   Cover everything that the topic needs, and nothing more. Let the content set the number of scenes.
   For more than about 12 scenes, put the scenes in chapters: start each chapter with a short scene that names it,
   and put the chapter list in `SPEC.md`.
   Start where the viewer is (a question they would ask), and end on the one idea in one line.
   Write the words for the ear: "three point two", not "3.2"; "skills dot s h", not "skills.sh"; spell out a hard name ("runpod c t l").
   Show the script to the user before you record, unless they asked for no stops.
5. **Record the voice**, one file for each scene:
   ```bash
   source ~/.zshrc; python3 ~/.claude/skills/explain-video/scripts/voice.py "$V/<slug>"
   ```
   To change one scene later: edit its line, then run `voice.py <dir> --only N` and `words.sh <dir> N`.
6. **Get the word times**: `bash ~/.claude/skills/explain-video/scripts/words.sh "$V/<slug>"`.
   Compare the words with the script. Whisper writes "3.2" and "skills.sh", which is good for captions.
   Fix a name that whisper splits ("Create issue") with `JOIN` in `scenes.py`, scoped to its scene.
7. **Write `SPEC.md` and `scenes.py`.** Start from `examples/skills-update/` (its `SPEC.md`, `scenes.py` and `lines.txt`).
   `scenes.py` defines `SCENE_BODIES`, one `scene(no, css, html, js)` for each voice file.
   Time each part with `at(scene_no, "word")`, so it appears when the voice names it.
   The helpers are `appear`, `stamp` and `type`. The look is grid paper, paper sheets, a terminal window and stamps.
   Keep a scene's title on screen from its first frame. Keep all content above y = 860, because the captions use the band below it.
   Give every positioned element `position: absolute`.
8. **Build and check**:
   ```bash
   cd "$V/<slug>" && python3 build.py
   node ~/.claude/skills/hyperframes/scripts/plugin-cli.mjs check --json
   node ~/.claude/skills/hyperframes/scripts/plugin-cli.mjs snapshot --review
   ```
   Fix every check finding. Look at `review-beats.jpg` and fix each empty frame, each overlap and each wrong caption. Write `REVIEW.md`.
9. **Preview, then render**:
   ```bash
   node ~/.claude/skills/hyperframes/scripts/plugin-cli.mjs preview --background
   node ~/.claude/skills/hyperframes/scripts/plugin-cli.mjs render --format=mp4
   ```
10. **Set the loudness** to −16 LUFS, because the raw voice is about −20 LUFS:
    ```bash
    ffmpeg -v error -i renders/<file>.mp4 -c:v copy -af loudnorm=I=-16:TP=-1.5:LRA=11 -c:a aac -b:a 192k renders/<slug>-final.mp4
    ```
11. **Measure the result**: the video and audio lengths must agree (`ffprobe`), and the only long silences must be the pauses between scenes (`silencedetect`).

## Reply

Give the conclusion in 2–4 lines, then the link to the final MP4 as the last line.
Say what you measured and what you did not do: nobody listened to the sound.

## Files

- `scripts/voice.py`: Fish Audio voice for each scene, and `timing.json`.
- `scripts/words.sh`: word times for each voice file.
- `templates/build.py`: the engine. It writes `index.html`, the scenes and the captions from `timing.json`, the word files and `scenes.py`. Do not edit it for one video.
- `examples/skills-update/`: a finished example (83 s, 7 scenes). Its length is not a target.

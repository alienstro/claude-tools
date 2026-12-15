#!/usr/bin/env bash
# Get the time of each spoken word, one voice file at a time (times drift over one long file).
# Usage: words.sh <project-dir> [N]   writes assets/voice/s<N>.words.json
set -euo pipefail
P="$(cd "$1" && pwd)"
CLI="$HOME/.claude/skills/hyperframes/scripts/plugin-cli.mjs"
cd "$P"
n=$(grep -c . assets/voice/lines.txt)
for i in $(seq 1 "$n"); do
  [ -n "${2:-}" ] && [ "$2" != "$i" ] && continue
  node "$CLI" transcribe "assets/voice/s$i.mp3" --model small.en --json > "assets/voice/s$i.transcribe.log" 2>&1
  mv assets/voice/transcript.json "assets/voice/s$i.words.json"
  python3 -I -c "import json,sys; w=json.load(open(sys.argv[1])); print(f's$i: {len(w)} words: ' + ' '.join(x['text'] for x in w))" "assets/voice/s$i.words.json"
done

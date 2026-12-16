#!/usr/bin/env bash
# Print one status line for each worker of a ship-fast run. Use it from a Monitor.
# Usage: status.sh <run>
run=${1:?run name}
repo=$(git rev-parse --show-toplevel) || exit 2
base="$HOME/.ship-fast/$(basename "$repo")/$run"
[ -d "$base" ] || { echo "no run at $base"; exit 1; }
for d in "$base"/*/; do
  [ -d "$d" ] || continue
  p=$(basename "$d")
  case "$p" in *.review) continue ;; esac
  size=$(cat "$base/$p".*.log 2>/dev/null | wc -c | tr -d ' ')
  r="$d/.ship-fast/RESULT.md"
  if [ -L "$r" ]; then result="STATUS: link refused"; else result=$(head -1 "$r" 2>/dev/null || echo "STATUS: running"); fi
  review=$(grep -m1 "^VERDICT: " "$base/$p.review/REVIEW.md" 2>/dev/null || echo "VERDICT: none")
  echo "$p | log ${size}B | $result | $review"
done

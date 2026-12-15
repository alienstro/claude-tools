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
  size=$(cat "$base/$p".*.log 2>/dev/null | wc -c | tr -d ' ')
  result=$(head -1 "$d/.ship-fast/RESULT.md" 2>/dev/null || echo "STATUS: running")
  review=$(head -1 "$d/.ship-fast/REVIEW.md" 2>/dev/null || echo "VERDICT: none")
  echo "$p | log ${size}B | $result | $review"
done

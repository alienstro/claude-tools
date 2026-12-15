#!/usr/bin/env bash
# Start one headless worker for the ship-fast skill. Run it as a background task.
# Usage: spawn-worker.sh build|review <run> <part> [model]
set -uo pipefail

role=${1:?build or review} run=${2:?run name} part=${3:?part name} model=${4:-sonnet}
skill_dir=$(cd "$(dirname "$0")/.." && pwd)
repo=$(git rev-parse --show-toplevel) || exit 2
base="$HOME/.ship-fast/$(basename "$repo")/$run"
wt="$base/$part"
plan="$repo/plans/$run/$part/PLAN.md"
settings="$base/$part.settings.json"
log="$base/$part.$role.log"

[ -f "$plan" ] || { echo "ERROR: no plan at $plan" >&2; exit 2; }
git -C "$repo" rev-parse --verify -q "ship/$run" >/dev/null || { echo "ERROR: no branch ship/$run" >&2; exit 2; }
mkdir -p "$base"

# Keep the worker files out of every commit. All worktrees share this exclude file.
exclude="$(git -C "$repo" rev-parse --git-common-dir)/info/exclude"
grep -qx '.ship-fast/' "$exclude" 2>/dev/null || echo '.ship-fast/' >> "$exclude"

# Sandbox: Bash can write only in the worktree and the package caches. Tested: acceptEdits
# confines the file tools, --dangerously-skip-permissions does not.
cat > "$settings" <<EOF
{
  "sandbox": {
    "enabled": true,
    "autoAllowBashIfSandboxed": true,
    "allowUnsandboxedCommands": false,
    "filesystem": {
      "allowWrite": ["$HOME/.npm", "$HOME/.cache", "$HOME/Library/Caches", "$HOME/.pnpm-store", "$HOME/Library/pnpm"],
      "denyRead": ["$HOME/.ssh", "$HOME/.aws", "$HOME/.config/gh", "$HOME/.claude"]
    },
    "network": {
      "allowedDomains": ["api.anthropic.com", "registry.npmjs.org", "pypi.org", "files.pythonhosted.org", "github.com", "codeload.github.com", "objects.githubusercontent.com"]
    }
  },
  "permissions": {
    "deny": ["Read($HOME/.ssh/**)", "Read($HOME/.aws/**)", "Read($HOME/.config/gh/**)", "Read(**/.env)", "Read(**/.env.*)", "Edit(**/.env)", "Bash(git push*)", "Bash(git commit*)"]
  }
}
EOF

if [ "$role" = build ]; then
  [ -d "$wt" ] || git -C "$repo" worktree add -q -b "ship/$run--$part" "$wt" "ship/$run" || exit 2
  mkdir -p "$wt/.ship-fast"
  cp "$plan" "$wt/.ship-fast/PLAN.md"
  # A rebuild needs a fresh review, so remove the old verdict too.
  rm -f "$wt/.ship-fast/RESULT.md" "$wt/.ship-fast/REVIEW.md"
  cd "$wt" || exit 2
  claude -p --model "$model" \
    --output-format stream-json --verbose \
    --permission-mode acceptEdits \
    --setting-sources project \
    --strict-mcp-config \
    --disable-slash-commands \
    --settings "$settings" \
    --append-system-prompt "$(cat "$skill_dir/worker-protocol.md")" \
    "Read .ship-fast/PLAN.md and do it exactly. Write .ship-fast/RESULT.md as your last action." \
    < /dev/null > "$log" 2>&1
  code=$?
  out="$wt/.ship-fast/RESULT.md"
elif [ "$role" = review ]; then
  [ -d "$wt" ] || { echo "ERROR: no worktree $wt" >&2; exit 2; }
  cd "$wt" || exit 2
  # .ship-fast/ is in info/exclude, so a plain add skips it. The worker never commits, so
  # HEAD is its start point; the tip of ship/<run> moves when other parts merge.
  git add -A -N
  git diff HEAD > .ship-fast/DIFF.patch
  # The reviewer cannot read outside the worktree, so copy the Intent anti-pattern catalog in.
  catalog="$HOME/.claude/skills/intent/SKILL.md"
  [ -f "$catalog" ] && awk '/^## The UX Anti-Pattern Catalog/{on=1} on&&/^## /&&!/Anti-Pattern Catalog/{exit} on' \
    "$catalog" > .ship-fast/ANTI-PATTERNS.md
  # --restricted removes Bash and confines the file tools: the reviewer can only read.
  # stream-json makes the log grow, so the stuck alert of the monitor stays true.
  claude -p --model "$model" \
    --output-format stream-json --verbose \
    --restricted \
    --strict-mcp-config \
    --tools Read,Grep,Glob \
    --append-system-prompt "$(cat "$skill_dir/reviewer-protocol.md")" \
    "Review .ship-fast/DIFF.patch against .ship-fast/PLAN.md. Read .ship-fast/RESULT.md for the worker's claims." \
    < /dev/null > "$log" 2>&1
  code=$?
  jq -r 'select(.type=="result") | .result // empty' "$log" > .ship-fast/REVIEW.md 2>/dev/null
  out="$wt/.ship-fast/REVIEW.md"
else
  echo "ERROR: role must be build or review" >&2; exit 2
fi

echo "== $role $part exit=$code"
if [ -s "$out" ]; then head -20 "$out"; else echo "NO OUTPUT FILE: $out"; tail -20 "$log"; fi
exit "$code"

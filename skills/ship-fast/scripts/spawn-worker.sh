#!/usr/bin/env bash
# Start one headless worker for the ship-fast skill, or commit its result.
# Usage: spawn-worker.sh build|review|commit <run> <part> [model|commit-message]
set -uo pipefail

role=${1:?build, review or commit} run=${2:?run name} part=${3:?part name} arg4=${4:-}
model=${arg4:-sonnet}
skill_dir=$(cd "$(dirname "$0")/.." && pwd)
repo=$(git rev-parse --show-toplevel) || exit 2
common=$(cd "$(git -C "$repo" rev-parse --git-common-dir)" && pwd) || exit 2
base="$HOME/.ship-fast/$(basename "$repo")/$run"
wt="$base/$part"
rev="$base/$part.review"   # Review inputs and the verdict. The worker cannot write here.
plan="$repo/plans/$run/$part/PLAN.md"
settings="$base/$part.settings.json"
log="$base/$part.$role.log"

case "$part" in *[!A-Za-z0-9._-]*|'') echo "ERROR: part name must be [A-Za-z0-9._-]" >&2; exit 2 ;; esac
[ -f "$plan" ] || { echo "ERROR: no plan at $plan" >&2; exit 2; }
git -C "$repo" rev-parse --verify -q "ship/$run" >/dev/null || { echo "ERROR: no branch ship/$run" >&2; exit 2; }
mkdir -p "$base"

# The worker controls every file in its worktree, including the .git file. Git outside the
# sandbox must not trust it: check the link, and turn off hooks, fsmonitor and diff drivers.
safe_git() {
  local admin="$common/worktrees/$part"
  [ -f "$wt/.git" ] && [ ! -L "$wt/.git" ] || { echo "ERROR: $wt/.git is not a regular file" >&2; return 2; }
  [ "$(cat "$wt/.git")" = "gitdir: $admin" ] || { echo "ERROR: $wt/.git was changed" >&2; return 2; }
  git --git-dir="$admin" --work-tree="$wt" \
    -c core.hooksPath=/dev/null -c core.fsmonitor= -c core.sshCommand=false \
    -c diff.external= -c core.pager=cat "$@"
}

# Read a file that the worker wrote, only if it is a regular file and not a link.
read_worker_file() { [ -f "$1" ] && [ ! -L "$1" ] && cat -- "$1"; }

# Keep the worker files out of every commit. All worktrees share this exclude file.
exclude="$common/info/exclude"
grep -qx '.ship-fast/' "$exclude" 2>/dev/null || echo '.ship-fast/' >> "$exclude"

# Sandbox: Bash can write only in the worktree and the package caches. Tested: acceptEdits
# confines the file tools, --dangerously-skip-permissions does not.
cat > "$settings" <<EOF
{
  "disableAllHooks": true,
  "sandbox": {
    "enabled": true,
    "autoAllowBashIfSandboxed": true,
    "allowUnsandboxedCommands": false,
    "filesystem": {
      "allowWrite": ["$HOME/.npm", "$HOME/.cache", "$HOME/Library/Caches", "$HOME/.pnpm-store", "$HOME/Library/pnpm"],
      "denyRead": ["$HOME/.ssh", "$HOME/.aws", "$HOME/.azure", "$HOME/.kube", "$HOME/.docker", "$HOME/.gnupg",
                   "$HOME/.config/gh", "$HOME/.config/gcloud", "$HOME/.config/git", "$HOME/.claude", "$HOME/.impeccable",
                   "$HOME/.netrc", "$HOME/.git-credentials", "$HOME/.npmrc", "$HOME/.pypirc", "$HOME/Library/Keychains"]
    },
    "network": {
      "allowedDomains": ["api.anthropic.com", "registry.npmjs.org", "pypi.org", "files.pythonhosted.org", "codeload.github.com", "objects.githubusercontent.com"]
    }
  },
  "permissions": {
    "deny": ["Read($HOME/.ssh/**)", "Read($HOME/.aws/**)", "Read($HOME/.config/gh/**)", "Read($HOME/.netrc)", "Read($HOME/.git-credentials)",
             "Read(**/.env)", "Read(**/.env.*)", "Edit(**/.env)", "Bash(git push*)", "Bash(git commit*)", "Bash(git remote*)"]
  }
}
EOF

case "$role" in
build)
  [ -d "$wt" ] || git -C "$repo" worktree add -q -b "ship/$run--$part" "$wt" "ship/$run" || exit 2
  safe_git rev-parse --verify -q HEAD >/dev/null || exit 2
  # A worker could add hooks or settings for the next run: reset .claude/ to the base commit.
  [ -L "$wt/.claude" ] && rm -f -- "$wt/.claude"
  rm -rf -- "$wt/.claude"
  safe_git checkout -q HEAD -- .claude 2>/dev/null || true
  # Recreate the folder, so no link from an earlier run survives. A rebuild needs a new review.
  rm -rf -- "$wt/.ship-fast" "$rev"
  mkdir -p "$wt/.ship-fast"
  cp -- "$plan" "$wt/.ship-fast/PLAN.md"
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
  out=$(read_worker_file "$wt/.ship-fast/RESULT.md")
  ;;
review)
  [ -d "$wt" ] || { echo "ERROR: no worktree $wt" >&2; exit 2; }
  # Keep shots and DETECT.txt that the orchestrator put in the review folder.
  mkdir -p "$rev/shots"
  rm -rf -- "$rev/REVIEW.md" "$rev/DIFF.patch" "$rev/ANTI-PATTERNS.md" "$rev/PLAN.md" "$rev/RESULT.md" "$rev/TREE" "$rev/src"
  # Freeze the worktree into one tree object. The diff, the reviewer's copy and the commit all
  # use this tree, so a change after this point cannot reach the commit. .ship-fast/ is in
  # info/exclude, so the add skips it. The worker never commits, so HEAD is its start point.
  safe_git add -A || exit 2
  tree=$(safe_git write-tree) || exit 2
  echo "$tree" > "$rev/TREE"
  # --text: an in-tree .gitattributes cannot mark a file binary to hide its content.
  safe_git diff --text --no-ext-diff --no-textconv HEAD "$tree" > "$rev/DIFF.patch" || exit 2
  # A clean copy of the reviewed tree for the reviewer: links become plain files, and no
  # CLAUDE.md or .claude/ can instruct or configure the reviewer.
  mkdir -p "$rev/src"
  GIT_INDEX_FILE="$rev/index.tmp" safe_git read-tree "$tree" || exit 2
  GIT_INDEX_FILE="$rev/index.tmp" git --git-dir="$common/worktrees/$part" --work-tree="$rev/src" \
    -c core.hooksPath=/dev/null -c core.fsmonitor= -c core.symlinks=false checkout-index -a -f || exit 2
  rm -f -- "$rev/index.tmp"
  # -iname: macOS file systems ignore case, so claude.md would still load as CLAUDE.md.
  find "$rev/src" \( -iname CLAUDE.md -o -iname CLAUDE.local.md -o -iname .claude -o -iname AGENTS.md \) -prune -exec rm -rf {} +
  cp -- "$plan" "$rev/PLAN.md"
  read_worker_file "$wt/.ship-fast/RESULT.md" > "$rev/RESULT.md"
  catalog="$HOME/.claude/skills/intent/SKILL.md"
  [ -f "$catalog" ] && awk '/^## The UX Anti-Pattern Catalog/{on=1} on&&/^## /&&!/Anti-Pattern Catalog/{exit} on' \
    "$catalog" > "$rev/ANTI-PATTERNS.md"
  # The reviewer runs in the review folder, never in the worker's worktree. --restricted removes
  # Bash, ignores the settings files and confines the file tools; hooks are off as well.
  # stream-json makes the log grow, so the stuck alert of the monitor stays true.
  printf '{"disableAllHooks": true}\n' > "$base/$part.review-settings.json"
  cd "$rev" || exit 2
  claude -p --model "$model" \
    --output-format stream-json --verbose \
    --restricted \
    --strict-mcp-config \
    --settings "$base/$part.review-settings.json" \
    --tools Read,Grep,Glob \
    --append-system-prompt "$(cat "$skill_dir/reviewer-protocol.md")" \
    "The review folder is the current folder. Review DIFF.patch against PLAN.md. Read RESULT.md for the worker's claims. The reviewed files are in src/; read them when the diff is not enough." \
    < /dev/null > "$log" 2>&1
  code=$?
  jq -r 'select(.type=="result") | .result // empty' "$log" > "$rev/REVIEW.md" 2>/dev/null
  out=$(cat "$rev/REVIEW.md")
  ;;
commit)
  msg=${arg4:?commit message}
  [ -d "$wt" ] || { echo "ERROR: no worktree $wt" >&2; exit 2; }
  head -1 "$rev/REVIEW.md" 2>/dev/null | grep -qx 'VERDICT: PASS' || { echo "ERROR: no PASS verdict in $rev/REVIEW.md" >&2; exit 2; }
  tree=$(cat "$rev/TREE" 2>/dev/null) || { echo "ERROR: no reviewed tree in $rev/TREE" >&2; exit 2; }
  [ "$(safe_git cat-file -t "$tree" 2>/dev/null)" = tree ] || { echo "ERROR: $tree is not a tree" >&2; exit 2; }
  # Commit the reviewed tree itself, not the worktree as it is now.
  parent=$(safe_git rev-parse --verify HEAD) || exit 2
  c=$(safe_git commit-tree "$tree" -p "$parent" -m "$msg") || exit 2
  safe_git update-ref "refs/heads/ship/$run--$part" "$c" "$parent" || exit 2
  code=0
  out=$(safe_git log --oneline -1 "$c")
  ;;
*)
  echo "ERROR: role must be build, review or commit" >&2; exit 2 ;;
esac

echo "== $role $part exit=$code"
if [ -n "$out" ]; then printf '%s\n' "$out" | head -20; else echo "NO OUTPUT"; tail -20 "$log"; fi
exit "$code"

#!/usr/bin/env bash
# Start one headless worker for the ship-fast skill, or commit its result.
# Usage: spawn-worker.sh build|review|commit <run> <part> [model|commit-message]
#        spawn-worker.sh review-design <run> [model]
set -uo pipefail

role=${1:?build, review, commit or review-design} run=${2:?run name}
if [ "$role" = review-design ]; then part=design-gate arg4=${3:-opus}; else part=${3:?part name} arg4=${4:-}; fi
model=${arg4:-sonnet}
skill_dir=$(cd "$(dirname "$0")/.." && pwd)
repo=$(git rev-parse --show-toplevel) || exit 2
common=$(cd "$(git -C "$repo" rev-parse --git-common-dir)" && pwd -P) || exit 2
base="$HOME/.ship-fast/$(basename "$repo")/$run"
wt="$base/$part"
rev="$base/$part.review"   # Review inputs and the verdict. The worker cannot write here.
plan="$repo/plans/$run/$part/PLAN.md"
settings="$base/$part.settings.json"
log="$base/$part.$role.log"

# Write the files of a tree object to a folder. Not `git archive`: an in-tree .gitattributes
# can hide files from it. Links become plain files.
export_tree() {   # <git-dir> <tree> <folder>
  mkdir -p "$3" && GIT_INDEX_FILE="$3.index" git --git-dir="$1" read-tree "$2" &&
    GIT_INDEX_FILE="$3.index" git --git-dir="$1" --work-tree="$3" -c core.hooksPath=/dev/null \
      -c core.fsmonitor= -c core.symlinks=false checkout-index -a -f || return 2
  rm -f -- "$3.index"
  # -iname: macOS file systems ignore case, so claude.md would still load as CLAUDE.md.
  find "$3" \( -iname CLAUDE.md -o -iname CLAUDE.local.md -o -iname .claude -o -iname AGENTS.md \) -prune -exec rm -rf {} +
}
write_catalog() {
  local catalog="$HOME/.claude/skills/intent/SKILL.md"
  [ ! -f "$catalog" ] || awk '/^## The UX Anti-Pattern Catalog/{on=1} on&&/^## /&&!/Anti-Pattern Catalog/{exit} on' "$catalog" > "$1"
}
# --restricted removes Bash, ignores the settings files and confines the file tools.
# stream-json makes the log grow, so the stuck alert of the monitor stays true.
run_reviewer() {   # <folder> <protocol> <prompt>; writes REVIEW.md in the folder
  printf '{"disableAllHooks": true}\n' > "$base/$part.review-settings.json"
  cd "$1" || exit 2
  claude -p --model "$model" \
    --output-format stream-json --verbose \
    --restricted \
    --strict-mcp-config \
    --settings "$base/$part.review-settings.json" \
    --tools Read,Grep,Glob \
    --append-system-prompt "$(cat "$skill_dir/$2")" \
    "$3" < /dev/null > "$log" 2>&1
  code=$?
  jq -r 'select(.type=="result") | .result // empty' "$log" > "$1/REVIEW.md" 2>/dev/null
  out=$(cat "$1/REVIEW.md")
}
# The first VERDICT line counts, also when a reviewer writes a summary line before it.
passed() { grep -m1 '^VERDICT: ' "$1/REVIEW.md" 2>/dev/null | grep -qx 'VERDICT: PASS'; }

# The design gate: no builder starts before a reviewer passed the committed design.
approval="$base/DESIGN-APPROVED"   # Workers cannot write here.
design_tree() { git -C "$repo" rev-parse --verify -q "ship/$run:design"; }
if [ "$role" = review-design ]; then
  fail=0; miss() { echo "ERROR: $1" >&2; fail=1; }
  commit=$(git -C "$repo" rev-parse --verify -q "ship/$run^{commit}") || { echo "ERROR: no branch ship/$run" >&2; exit 2; }
  tree=$(git -C "$repo" rev-parse --verify -q "$commit:design") || { echo "ERROR: no design/ committed on ship/$run" >&2; exit 2; }
  has() { git -C "$repo" cat-file -e "$commit:$1" 2>/dev/null || miss "missing on ship/$run: $1"; }
  has PRODUCT.md; has design/tokens.css
  for s in main empty busy error confirm; do has "design/screens/$s.html"; has "design/png/$s.png"; done
  [ "$fail" = 0 ] || exit 2
  # A re-review checks the last FAIL list, so the rounds converge. Workers cannot write here.
  prior="$base/design-gate.prior.md"
  if [ -f "$rev/REVIEW.md" ] && ! passed "$rev"; then cp -- "$rev/REVIEW.md" "$prior"; fi
  rm -rf -- "$rev" "$approval"
  mkdir -p "$rev" || exit 2
  export_tree "$common" "$tree" "$rev/design" || exit 2
  git -C "$repo" cat-file blob "$commit:PRODUCT.md" > "$rev/PRODUCT.md" || exit 2
  # Exit 0 of detect means no finding.
  "$HOME/.claude/skills/impeccable/scripts/impeccable" detect "$rev/design" >&2 || { echo "ERROR: impeccable detect did not pass on design/" >&2; exit 2; }
  write_catalog "$rev/ANTI-PATTERNS.md"
  if [ -f "$prior" ]; then
    cp -- "$prior" "$rev/PRIOR-REVIEW.md"
    ask="Re-review the design in the current folder. Read every PNG in design/png first, then PRIOR-REVIEW.md. Follow the re-review rules of your protocol."
  else
    ask="Review the design in the current folder. Read every PNG in design/png first."
  fi
  run_reviewer "$rev" design-reviewer-protocol.md "$ask"
  echo "== $role $run exit=$code"
  if [ -n "$out" ]; then printf '%s\n' "$out" | head -45; else echo "NO OUTPUT"; tail -20 "$log"; fi
  [ "$code" = 0 ] || exit "$code"
  passed "$rev" || exit 1
  rm -f -- "$prior"; echo "$tree" > "$approval"; exit 0
fi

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
  [ -f "$approval" ] && [ "$(head -1 "$approval")" = "$(design_tree)" ] || {
    echo "ERROR: the design on ship/$run has no PASS, or it changed after the PASS. Run review-design." >&2; exit 2; }
  [ -d "$wt" ] || git -C "$repo" worktree add -q -b "ship/$run--$part" "$wt" "ship/$run" || exit 2
  safe_git rev-parse --verify -q HEAD >/dev/null || exit 2
  # A worker could add hooks or settings for the next run: reset .claude/ to the base commit.
  [ -L "$wt/.claude" ] && rm -f -- "$wt/.claude"
  rm -rf -- "$wt/.claude"
  safe_git checkout -q HEAD -- .claude 2>/dev/null || true
  # Recreate the folder, so no link from an earlier run survives. A rebuild needs a new review.
  # Keep the last FAIL list for the re-review before the review folder goes.
  if [ -f "$rev/REVIEW.md" ] && ! passed "$rev"; then cp -- "$rev/REVIEW.md" "$base/$part.prior.md"; fi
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
  # A re-review checks the last FAIL list, so the fix rounds converge. Workers cannot write here.
  prior="$base/$part.prior.md"
  if [ -f "$rev/REVIEW.md" ] && ! passed "$rev"; then cp -- "$rev/REVIEW.md" "$prior"; fi
  rm -rf -- "$rev/PRIOR-REVIEW.md" "$rev/REVIEW.md" "$rev/DIFF.patch" "$rev/ANTI-PATTERNS.md" "$rev/PLAN.md" "$rev/RESULT.md" "$rev/TREE" "$rev/src"
  # Freeze the worktree into one tree object. The diff, the reviewer's copy and the commit all
  # use this tree, so a change after this point cannot reach the commit. .ship-fast/ is in
  # info/exclude, so the add skips it. The worker never commits, so HEAD is its start point.
  safe_git add -A || exit 2
  tree=$(safe_git write-tree) || exit 2
  echo "$tree" > "$rev/TREE"
  # A UI change needs a picture of the real app next to its mock.
  # -z: git quotes unusual file names in its normal output, which would hide the extension.
  safe_git diff --name-only -z --no-renames HEAD "$tree" > "$rev/names" || exit 2
  ui=0
  shopt -s nocasematch
  while IFS= read -r -d '' f; do
    case "$f" in
      design/*) ;;
      *.html|*.css|*.scss|*.sass|*.less|*.tsx|*.jsx|*.vue|*.svelte|*.astro|*.swift) ui=1 ;;
    esac
  done < "$rev/names"
  shopt -u nocasematch
  rm -f -- "$rev/names"
  if [ "$ui" = 1 ]; then
    ok=0
    for m in "$rev"/shots/*.mock.png; do [ -f "$m" ] && [ -f "${m%.mock.png}.png" ] && ok=1; done
    [ "$ok" = 1 ] || { echo "ERROR: this part changes UI. Put <screen>.png and <screen>.mock.png in $rev/shots first." >&2; exit 2; }
  fi
  # --text: an in-tree .gitattributes cannot mark a file binary to hide its content.
  safe_git diff --text --no-ext-diff --no-textconv HEAD "$tree" > "$rev/DIFF.patch" || exit 2
  # A clean copy of the reviewed tree for the reviewer: links become plain files, and no
  # CLAUDE.md or .claude/ can instruct or configure the reviewer.
  export_tree "$common" "$tree" "$rev/src" || exit 2
  cp -- "$plan" "$rev/PLAN.md"
  read_worker_file "$wt/.ship-fast/RESULT.md" > "$rev/RESULT.md"
  write_catalog "$rev/ANTI-PATTERNS.md"
  # The reviewer runs in the review folder, never in the worker's worktree.
  ask="The review folder is the current folder. Review DIFF.patch against PLAN.md. Read RESULT.md for the worker's claims. The reviewed files are in src/; read them when the diff is not enough."
  if [ -f "$prior" ]; then
    cp -- "$prior" "$rev/PRIOR-REVIEW.md"
    ask="$ask This is a re-review: read PRIOR-REVIEW.md and follow the re-review rules of your protocol."
  fi
  run_reviewer "$rev" reviewer-protocol.md "$ask"
  ;;
commit)
  msg=${arg4:?commit message}
  [ -d "$wt" ] || { echo "ERROR: no worktree $wt" >&2; exit 2; }
  passed "$rev" || { echo "ERROR: no PASS verdict in $rev/REVIEW.md" >&2; exit 2; }
  tree=$(cat "$rev/TREE" 2>/dev/null) || { echo "ERROR: no reviewed tree in $rev/TREE" >&2; exit 2; }
  [ "$(safe_git cat-file -t "$tree" 2>/dev/null)" = tree ] || { echo "ERROR: $tree is not a tree" >&2; exit 2; }
  # Commit the reviewed tree itself, not the worktree as it is now.
  parent=$(safe_git rev-parse --verify HEAD) || exit 2
  c=$(safe_git commit-tree "$tree" -p "$parent" -m "$msg") || exit 2
  safe_git update-ref "refs/heads/ship/$run--$part" "$c" "$parent" || exit 2
  rm -f -- "$base/$part.prior.md"
  code=0
  out=$(safe_git log --oneline -1 "$c")
  ;;
*)
  echo "ERROR: role must be build, review or commit" >&2; exit 2 ;;
esac

echo "== $role $part exit=$code"
if [ -n "$out" ]; then printf '%s\n' "$out" | head -20; else echo "NO OUTPUT"; tail -20 "$log"; fi
exit "$code"

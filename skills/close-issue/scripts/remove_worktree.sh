#!/usr/bin/env bash
# Remove the Orca worktree of one merged issue, after the safety checks of SKILL.md step 8.
# Usage: remove_worktree.sh <owner/repo> <issue> <PR head branch> [--force]
# Exit 0: removed, or no worktree. Exit 2: main or current worktree. Exit 3: unsaved work (rerun with --force after the user says yes).
set -uo pipefail
repo=$1 issue=$2 branch=$3 force=${4:-}

find_wt() { # The issue: selector is not scoped to a repository, so check the remote too.
  local j p
  j=$(orca worktree show --worktree "$1" --json 2>/dev/null) || return 1
  p=$(jq -r '.result.worktree.path // empty' <<<"$j")
  [ -n "$p" ] && git -C "$p" remote get-url origin 2>/dev/null | grep -qi "$repo" || return 1
  echo "$j"
}
j=$(find_wt "issue:$issue") || j=$(find_wt "branch:$branch") || { echo "#$issue: no worktree"; exit 0; }
p=$(jq -r '.result.worktree.path' <<<"$j")
main=$(jq -r '.result.worktree.isMainWorktree' <<<"$j")

if [ "$main" = true ] || [[ "$PWD/" == "$p/"* ]]; then
  echo "#$issue: STOP, $p is the main worktree or holds this session"; exit 2
fi

dirty=$(git -C "$p" status --porcelain)
up=$(git -C "$p" rev-parse --abbrev-ref '@{u}' 2>/dev/null || echo "origin/$branch")
if git -C "$p" rev-parse -q --verify "$up" >/dev/null; then
  ahead=$(git -C "$p" log --oneline "$up..HEAD")
else
  ahead="no remote branch $up: all commits are local"
fi
if { [ -n "$dirty" ] || [ -n "$ahead" ]; } && [ "$force" != --force ]; then
  echo "#$issue: UNSAVED work in $p"; [ -n "$dirty" ] && echo "$dirty"; [ -n "$ahead" ] && echo "$ahead"
  exit 3
fi

n=$(orca terminal list --worktree "path:$p" --json 2>/dev/null | jq -r '.result.totalCount // 0')
[ "$n" != 0 ] && orca terminal close --worktree "path:$p" --all --json >/dev/null
orca worktree rm --worktree "path:$p" ${force:+--force} --json >/dev/null
if [ -d "$p" ] || orca worktree list --json | jq -e --arg p "$p" '[.. | objects | select(.path? == $p)] | length > 0' >/dev/null; then
  echo "#$issue: FAILED, $p is still there"; exit 1
fi
echo "#$issue: removed $p (closed $n terminals, branch kept)"

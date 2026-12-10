#!/usr/bin/env bash
# Remove each Orca worktree of the named repositories whose PR merged, or whose linked issue is
# closed with no open PR. remove_worktree.sh does the safety checks for each one.
# Usage: sweep_worktrees.sh [--dry-run] <owner/repo>...
# Prints one line for each worktree that it removes or keeps. Exit 0 always; read the lines.
set -uo pipefail
dry=; [ "${1:-}" = --dry-run ] && { dry=1; shift; }
here=$(cd "$(dirname "$0")" && pwd)
repos=" $* "

# Orca lists a worktree more than one time; keep one row for each path, with its linked issue.
orca worktree list --json | jq -r '
  [.. | objects | select(.path? and .branch?)] | group_by(.path)[]
  | {p: .[0].path, b: (.[0].branch | sub("^refs/heads/"; "")), main: any(.[]; .isMainWorktree == true),
     i: ([.[].linkedIssue | select(. != null)][0] // "")}
  | select(.main | not) | select(.b != "") | [.p, .b, (.i | tostring)] | @tsv' |
while IFS=$'\t' read -r p b i; do
  r=$(git -C "$p" remote get-url origin 2>/dev/null | sed -E 's#.*github\.com[:/]##; s#\.git$##')
  [[ -n "$r" && "$repos" == *" $r "* ]] || continue
  # A branch that PRs merge into, such as dev or staging, is a base branch, not finished work.
  [ -n "$(gh pr list --repo "$r" --base "$b" --state all --limit 1 --json number -q '.[].number' </dev/null)" ] && continue
  prs=$(gh pr list --repo "$r" --head "$b" --state all --json number,state -q '[.[] | "\(.state)#\(.number)"] | join(" ")' </dev/null)
  m=$(grep -o 'MERGED#[0-9]*' <<<"$prs" | head -1)
  if [ -n "$m" ]; then why="PR ${m#MERGED} merged"
  elif [[ " $prs" == *" OPEN#"* || -z "$i" ]]; then continue
  elif [ "$(gh issue view "$i" --repo "$r" --json state -q .state </dev/null)" = CLOSED ]; then why="issue #$i closed"
  else continue; fi
  if [ -n "$dry" ]; then echo "$r $b: would remove $p ($why)"; continue; fi
  out=$(bash "$here/remove_worktree.sh" "$r" "${i:-0}" "$b" </dev/null); code=$?
  echo "$r $b ($why): exit $code: ${out#\#*: }"
done

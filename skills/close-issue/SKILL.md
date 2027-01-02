---
name: close-issue
description: Use when a pull request fixes a GitHub issue and the user wants the two linked and the issue closed. Adds "Closes #N" to the PR body, comments "Fixed by #PR" on the issue, closes the issue after the PR merges, sets the issue's project-board Status to "For Testing" so QA picks it up, and then stops the agent session of the issue's Orca worktree (from /handoff-issue) and removes that worktree. Each run also removes the leftover worktrees of merged PRs and closed issues. Use it when the user says "/close-issue", "merge it" for a PR that fixes an issue, "I merged it", "close the issue", "close #42 with #57", "link the PR to the issue", "put the PR in the issue", "the PR is merged, close the ticket", or "mark the issue as fixed", even if they do not say "link" or name the board. Needed because a PR to a branch other than the default branch (such as dev) never closes or links its issue by itself.
---

# Close Issue

Link a pull request and the issue that it fixes on both sides. Close the issue when the PR is
merged. Move the issue to "For Testing" on the project board.

## Why this skill exists

GitHub reads `Closes #N` only in a PR to the **default branch**. Many teams merge feature PRs
into another branch, such as `dev`, and the default branch is `main`. So GitHub does not close
the issue, and it does not fill the "closing issues" link of the PR. The `#N` text still makes a cross-reference, and
the `issues-version` skill reads that cross-reference to find the release of each issue. This
skill does by hand what GitHub does not do for that branch.

## Inputs

- The PR: a number or a URL in the arguments. If there is none, use the PR of the current
  branch: `gh pr view --json number`.
- The issue: a number or a URL in the arguments. If there is none, look for it in this order:
  1. `#N` in the PR body.
  2. A number in the branch name, such as `fix/350-pay-page`.
  3. An open issue whose title matches the words of the branch name:
     `gh issue list --state open --search "<words> in:title"`.

  Ask the user to confirm an issue that you found in step 2 or 3. A wrong match closes the
  wrong issue.

  If the user says that the PR has no issue, or if the three searches find no issue, do not
  ask. Do only step 1 (read the PR state), step 8 (close the Orca worktree) and step 9. Skip steps 2
  to 7. Then write the "No issue" report.
- One PR can fix more than one issue. Do each step for each issue.

## Steps

1. **Read the state.**

   ```sh
   gh pr view <pr> --json number,title,url,state,mergedAt,baseRefName,body
   gh issue view <issue> --json number,title,state,url,comments
   gh repo view --json nameWithOwner,defaultBranchRef
   ```

   Stop and tell the user if the PR state is `CLOSED` and `mergedAt` is empty. A PR that was
   closed without a merge does not fix the issue, so do not link or close anything.

2. **Put the issue in the PR.** Search the PR body for `#<issue>` or the issue URL. If the body
   does not name the issue, add one line at the end of the body:

   ```
   Closes #<issue>
   ```

   Write the body to a file in the scratchpad and run `gh pr edit <pr> --body-file <file>`.
   Do not use `--body` with an inline string, because the shell can change backticks and `$`
   in the body. Keep the rest of the body unchanged. For more than one issue, put each on its
   own line.

3. **Put the PR in the issue.** Search the issue comments for `#<pr>` or the PR URL. If no
   comment names the PR, post one comment:

   ```
   Fixed by #<pr>.
   ```

   If the PR is merged, add the base branch: `Fixed by #<pr>, merged into \`dev\`.` If the PR
   is still open, write `Fix in review: #<pr>.` Keep the comment to one line. The PR holds the
   details.

4. **Check that the fix can reach the test environment.** Skip this step when the PR is
   still open. Find the branch that the test
   environment deploys: read `team.local.md`, `AGENTS.md`, or `on.push.branches` of the deploy
   workflow. When the PR base is a different branch, such as a feature branch or a stack
   branch, check that the deploy branch holds the merge commit:

   ```sh
   gh api repos/<owner>/<name>/compare/<deploy branch>...<merge commit sha> --jq .status
   ```

   `behind` or `identical` means that the deploy branch holds the fix. For each other answer,
   do not do steps 5 and 6: do not close the issue and do not move the card. Add one comment: `Merged into \`<base>\`. Not on \`<deploy branch>\` yet.`
   Tell the user which PR must merge first. A tester cannot test a fix that the test
   environment does not run.

5. **Close the issue only when the PR is merged.**
   - PR merged and issue open: `gh issue close <issue> --reason completed`.
   - PR merged and issue already closed: do nothing. GitHub closes it by itself for a PR to the
     default branch.
   - PR open: do not close. Tell the user to run `/close-issue` again after the merge. A PR in
     review can still change, close, or get a revert.

6. **Move the card on the board.** Do this step only after step 5 closed the issue, or found it
   closed. A board can have a rule "Item closed → Done", and that rule fires on the close.
   A status that you set after the close replaces the status of that rule.

   ```sh
   python3 ~/.claude/skills/close-issue/scripts/set_board_status.py \
     --repo <owner>/<name> --issue <issue> --status "For Testing"
   ```

   The script prints one line for each board that holds the issue. If a board has no
   "For Testing" status, the script does not change that card. Tell the user the statuses
   that the board has. If the PR is still open, skip this step.

7. **Check the result.** Read the issue state and the PR body again:

   ```sh
   gh issue view <issue> --json state,stateReason
   gh pr view <pr> --json body -q .body | grep -n "#<issue>"
   ```

   Run the board script again with `--dry-run`. It must say `already set` for each board.

8. **Close the Orca worktree.** Do this step only when the PR is merged. Skip it when the PR is
   open, because the agent can still need to fix review comments. This step is not optional:
   a merged issue that keeps its worktree leaves an idle agent and a stale folder in Orca.
   - If a `handoff-issue` watch for this agent runs in this session, stop it with `TaskStop`.
     A watch that stays on reports a false `QUIET` after 5 minutes.
   - Run the script. It finds the worktree by `issue:<issue>`, then by `branch:<PR head branch>`,
     and checks that the worktree belongs to `<owner>/<name>`, because the `issue:` selector
     also matches an issue of the same number in another repository. It then does the checks,
     closes the terminals, removes the worktree, keeps the branch, and checks that the folder
     is gone:

     ```sh
     bash ~/.claude/skills/close-issue/scripts/remove_worktree.sh <owner>/<name> <issue> <PR head branch>
     ```

   - Exit 0 prints `removed <path>` or `no worktree`. Exit 2 means the main worktree or the
     worktree of this session: stop and tell the user. Exit 3 prints the unsaved work: show it
     to the user, and run the script again with `--force` only after the user says yes.

9. **Remove the leftover worktrees.** Do this step in each run, also when the PR is open. An
   issue that an agent closed with a plain `gh issue close` keeps its worktree, because step 8
   never ran. The sweep finds each Orca worktree of the
   named repositories whose PR merged, or whose linked issue is closed with no open PR. It
   skips the main worktree, a detached HEAD and each base branch, such as `dev` or
   `staging`. It then runs `remove_worktree.sh` with the same checks for each one:

   ```sh
   bash ~/.claude/skills/close-issue/scripts/sweep_worktrees.sh <owner>/<name> [<owner>/<name>...]
   ```

   - Name the PR's repository. Also name each repository that `team.local.md` in this skill
     folder, or the user's memory or rules, name for a close, such as an app repository and its
     API repository.
   - Add `--dry-run` first when the user wants to see the list before the removal.
   - Each line ends with the result of `remove_worktree.sh`. Treat exit 2 and exit 3 as in
     step 8.

**Several issues in one run.** Do steps 5, 6 and 8 for each issue in the same loop, so that a
long run or a context compaction cannot stop the run after the close and before the removal.
Run step 9 one time after the loop. Then run this check. It must print no row for an issue of this run:

```sh
orca worktree list --json | jq -r '.. | objects | select(.linkedIssue? != null) | "\(.linkedIssue) \(.path)"'
```

## Report

Write the report in ASD-STE100 Simplified Technical English. Use this shape:

```markdown
Issue #<issue> is <closed / still open, because PR #<pr> is not merged>.

| | Before | Now |
| --- | --- | --- |
| PR #<pr> body | <no link to the issue / named the issue> | **Closes #<issue>** / no change |
| Issue #<issue> comment | <no link to the PR> | **"Fixed by #<pr>, merged into `dev`."** |
| Issue #<issue> state | Open | **Closed (completed)** |
| Board <name> Status | <old status> | **For Testing** |
| Agent session | Running | **Stopped** (Orca closed <n> terminals) |
| Worktree folder `<path>` | Present | **Removed** |

<Next step, if any: "Run /close-issue again after PR #<pr> merges.">
```

When the PR has no issue, use this shorter shape:

```markdown
PR #<pr> has no issue, so no issue changed.

| | Before | Now |
| --- | --- | --- |
| Agent session | Running | **Stopped** (Orca closed <n> terminals) |
| Worktree folder `<path>` | Present | **Removed** |
```

After the table, add one row for each worktree that step 9 removed or kept, with its reason
(`PR #N merged` or `issue #N closed`). Write "Leftover worktrees: none" when the sweep printed
nothing.

Write "no change" in a row when the link or the state was already there. Leave out the two
worktree rows only when the script printed `no worktree` or the PR is still open.

## Rules

- Do not close an issue for a PR that is not merged.
- Do not remove a worktree for a PR that is not merged, unless its issue is closed and no PR
  of the branch is open. Never remove a worktree with unsaved work that the user did not
  approve to lose.
- Do not close an issue with a plain `gh issue close` after a merge. Run this skill, so that
  steps 8 and 9 remove the worktree.
- Do not post a second comment or add a second `Closes` line. Run the skill two times and the
  result stays the same.
- Do not name Claude, Claude Code, or an AI tool in a comment or in the PR body.
- Comments and PR edits are public to everyone with access to the repository. Write only the
  short link text above, with no secret, token, or customer data.

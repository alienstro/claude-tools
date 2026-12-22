---
name: handoff-issue
description: Use when the user wants a GitHub issue built in its own Orca worktree by a new agent session. Reads the issue, creates an Orca worktree and branch from the base branch, links the issue, starts a Claude (or Codex) session there with a complete task brief, and checks that the brief arrived. By default the agent ends with /do-tests, /create-commit, /create-pr and /code-review medium --fix. The PR target is the branch that the user names, such as "pr to dev", or else the target from the conversation, the issue or the repository rules. "local" or "no PR" gives a local commit only. Use it when the user says "/handoff-issue", "create a worktree and implement it there", "open a claude session in that worktree", "hand this issue off", "give issue 123 to another agent", "start a worker on this issue", or "handoff and pr to dev", even if they do not say "Orca".
---

# Hand off an issue

Give one GitHub issue to a new agent session in its own Orca worktree. The new session
knows nothing about this conversation. The brief that you write is all that it gets.

This is a full handoff. Report the worktree and the agent handle, then watch the agent until
it ends (step 11). The user must not need to ask "is it done?".

## Team values

Read `team.local.md` in this skill folder first, if it exists. It has one section for each
repository. Use only the section of the target repository. A section holds the repository,
the base branch, the gate command, the test limits and the early steps for the brief. A value in
`team.local.md` wins over an example in this file. Keep `team.local.md` out of a public
repository.

When `team.local.md` does not exist, read the `AGENTS.md` or `CLAUDE.md` of the repository
for the gate command and the test rules. Ask the user for a value that you cannot find.

## Does CI run on the PR target?

Do not assume that CI checks the PR. Many repositories run CI only for a PR to the default
branch. Read `on.pull_request` in each file of `.github/workflows/` (or the CI file of the
host), and look for the PR target in `branches`. The workflow file wins over a sentence in
`team.local.md` or `AGENTS.md`.

When no workflow runs for the PR target, `/do-tests` is the only check before the merge. Say
this in the report of the handoff, so that the user knows it.

## Caution: a second session uses memory

Each new agent session uses its own memory and CPU. On a small machine, start a session
only when the user asks for it. Start one session for each issue. Tell the user that a
second session runs.

## Two modes

| The user says | Mode | The agent ends with |
|---|---|---|
| `/handoff-issue <issues>` | PR (default) | `/do-tests`, `/create-commit`, `/create-pr` to the PR target that you find, then `/code-review <review level> --fix` while CI runs |
| `/handoff-issue <issues> and pr to <branch>` | PR | The same steps, to `<branch>` |
| `/handoff-issue <issues> local`, "no PR" or "do not push" | Local | A local commit. No push, no PR |

PR mode is the default. A `/handoff-issue` call is the approval to push and to open the PR,
so the agent must not stop to ask for it. Use the brief ending "PR mode" below.

### Find the PR target

You find the PR target before the handoff. The new agent cannot see this conversation, so
the brief must name the target. Take the first match in this order:

1. The branch that the user names, such as "pr to dev".
2. A target that the user stated earlier in this conversation for this work.
3. A target branch that the issue names, in its body, its comments or a linked PR.
4. The rule of the repository in `AGENTS.md` or `team.local.md`. For example, work for one
   app goes to its own integration branch.
5. The repository base ref from `orca repo list` (`worktreeBaseRef`).

Create the worktree from the PR target, so that the PR carries only the agent's commits.
If the PR target differs from the worktree base ref, pass `--base-branch <PR target>`.
In the report, name the PR target and the rule that chose it, so the user can stop a wrong one.

## Review level

The practice is risk-based review: the depth of the review fits the risk of the change.
You set the level and write it in the brief. A `high` review takes about 8 minutes, and a `medium` review about 2.

- `high`: the change adds, changes or removes logic for money, credit, sign-in, permissions,
  concurrency, a data migration or the states of a flow.
- `low`: the change adds no logic and touches no file of that list: docs, copy, a rename, or a
  removal of unused code. A `low` review does not check the repository rules.
- `medium`: all other work. A rename or a removal of unused code in a file of that list is also `medium`.
- When you are not sure, use the higher level.

## Steps

1. **Get the issue.** Take the number from the user, or from an issue that you created in
   this conversation. Read it with `gh issue view <number> --repo <owner>/<repo>`.
2. **Collect the decisions.** List each decision that the user made in this conversation
   about the issue, such as an approach that they approved or an open question that they
   answered. The new session cannot see the conversation, so each decision goes in the
   brief. If an open question in the issue has no answer, ask the user before the handoff.
3. **Resolve Orca.** Take the Orca repo id from `team.local.md`. If it is not there, or a
   command fails with "not found", run `orca repo list --json` and take the `id` of the row
   whose `path` is the repository. You do not need the `orca-cli` guide for this skill: the
   commands that it uses are all in this file.
4. **Choose the names.**
   - Worktree name: a short kebab-case name for the problem, such as
     `hide-console-conversations`.
   - Branch: `<prefix>/<worktree name>`. Take the prefix from the issue title, such as
     `feat`, `fix` or `chore`.
   - Base: the PR target from "Find the PR target". In Local mode, use the repository base
     ref from `orca repo list` (`worktreeBaseRef`). Pass `--base-branch` only when the base
     differs from `worktreeBaseRef`, or when the user asks for stacked work.
5. **Write the brief** in the format below. Save it to a file in the scratchpad, so that the
   shell does not change the quotes.
6. **Fetch the base and create the worktree:**

   ```bash
   git fetch origin <base branch>
   orca worktree create --repo id:<repoId> --name <worktree name> \
     --branch <branch> --issue <number> --no-parent \
     --agent claude --prompt "$(cat <brief file>)" --json
   ```

   Use `--agent codex` when the user asks for Codex. Add `--model` and `--effort` only when
   the user names them.
7. **Check the launch.** Read `result.launch` from the output:
   - `outcome.handle` is the agent handle.
   - `prompt.outcome` must be `journaled` or `handed-to-terminal`. Either value means that
     the brief arrived. Do not sleep and do not read the terminal to check it again.

   Then check one time that the agent exists and works (`state` is `working`):
   `orca agent list --worktree branch:<branch> --json | jq '.result.agents[] | {orcaSessionId, state}'`.
   A chat session has no terminal, so `orca terminal read` fails on it with
   `terminal_handle_stale`. Use `orca agent list`, `orca agent read <orcaSessionId>` and
   `orca agent send <orcaSessionId> "<text>"` for it.
   If the reply is lost, retry with `--retry-launch <operationId>`. Do not start a second
   agent.
8. **Assign the issue to the user.** Do this for each issue that you hand off, after the
   launch works. `@me` is the account that `gh` signs in with:

   ```bash
   gh issue edit <number> --repo <owner>/<repo> --add-assignee @me
   ```

   Keep the other assignees. If the call fails, tell the user, and do not stop the handoff.
9. **Move the issue to "In progress".** Do this for each issue after the launch works. Do
   not ask the user first. Read the board items of the issue, their status and the Status
   options:

   ```bash
   gh api graphql -F n=<number> -f o=<owner> -f r=<repo> -f query='query($o:String!,$r:String!,$n:Int!){repository(owner:$o,name:$r){issue(number:$n){projectItems(first:10){nodes{id status:fieldValueByName(name:"Status"){... on ProjectV2ItemFieldSingleSelectValue{name}} project{id title field(name:"Status"){... on ProjectV2SingleSelectField{id options{id name}}}}}}}}}'
   ```

   For each item, find the option whose name is "In progress" (ignore the case). Move the item
   only when its status is empty, comes before "In progress" in the option list, or is
   "Failed Testing". Do not move an item back from a later status, such as "For review",
   "Done" or "Won't Do":

   ```bash
   gh project item-edit --project-id <project id> --id <item id> \
     --field-id <Status field id> --single-select-option-id <In progress option id>
   ```

   If the issue is on no board, or the board has no "In progress" option, do not add it. Tell
   the user. If a call fails, tell the user, and do not stop the handoff.
10. **Report** to the user: the worktree path, the branch, the agent handle, the assignee, the
   board status of each issue (moved, or not moved and why), and a short list of what the
   brief tells the agent to do. In PR mode, name the PR target and the rule that chose it,
   and say if CI runs for that target (see "Does CI run on the PR target?").
   Tell the user that the agent pushes and opens the PR by itself, and that you watch the CI
   checks after its final report (step 11). Tell the user not to merge before that report: the
   PR opens before its code review ends.
11. **Watch the agent, then the CI checks.** Do not stop after the report. Each watch is one
   background Bash command (`run_in_background: true`). It uses no tokens until it exits. Do
   not poll the agent or the checks yourself.

   **11a. Watch the agent until it ends its turn.** The watch reads the agent state from Orca,
   by the `orcaSessionId` from step 7, so a second chat in the worktree does not confuse it.
   It works for a chat session and for a terminal agent:

   ```bash
   id=<orcaSessionId from step 7>; n=<number>; last=; quiet=0; idle=0
   while true; do
     sleep 60
     a=$(orca agent list --json 2>/dev/null | jq -c --arg id "$id" '.result.agents[] | select(.orcaSessionId==$id)')
     [ -z "$a" ] && { echo "GONE #$n: agent $id is not listed"; exit 1; }
     st=$(jq -r .state <<<"$a"); at=$(jq -r .updatedAt <<<"$a")
     case "$st" in
       done)
         # A turn can end while a background task runs: wait 3 polls before STOPPED.
         if { jq -r '.lastAssistantMessage // ""' <<<"$a"; orca agent read "$id" --limit 3 --json 2>/dev/null | jq -r '.result.entries[]? | select(.role=="assistant") | .text? // empty'; } | grep -q '## Done:'; then echo "DONE #$n $id"; exit 0; fi
         idle=$((idle+1)); [ "$idle" -ge 3 ] && { echo "STOPPED #$n $id: idle 3 min with no final report"; exit 2; } ;;
       blocked|waiting) echo "ASKS #$n $id: the agent needs a person"; exit 2 ;;
       *) idle=0 ;;
     esac
     if [ "$at" = "$last" ]; then quiet=$((quiet+1)); else quiet=0; last=$at; fi
     echo "$(date +%H:%M) #$n $st, quiet ${quiet} min"
     [ "$quiet" -ge 10 ] && { echo "QUIET #$n $id: no change for 10 min"; exit 2; }
   done
   ```

   When the command exits, read the agent at once with `orca agent read <id> --limit 3`, then:
   - `DONE`: relay the final report of the agent, with the PR link, at once. Do not wait for
     CI to relay it. In PR mode, start 11b.
   - `ASKS` or `STOPPED`: show the question or the last message to the user.
   - `QUIET`: the agent can be stuck. Show its last message.
   - `GONE`: the session ended. Show the last lines of `orca agent read`.

   **11b. Watch the CI checks of the PR** (PR mode only). Take the PR number from the report:

   ```bash
   pr=<PR number>
   for i in $(seq 1 8); do [ "$(gh pr checks "$pr" --json name --jq length 2>/dev/null || echo 0)" -gt 0 ] && break; sleep 15; done
   gh pr checks "$pr" --watch --fail-fast --interval 20 >/dev/null 2>&1
   s=$(gh pr checks "$pr" --json name,bucket 2>/dev/null)
   if [ "$(jq length <<<"${s:-[]}")" -eq 0 ]; then echo "CI NONE #$pr"; exit 0; fi
   # Decide from the buckets, not the exit code: a cancelled check is not a pass.
   pick() { jq -r --arg b "$1" '[.[]|select(.bucket==$b)|.name]|join(", ")' <<<"$s"; }
   f=$(pick fail); c=$(pick cancel); p=$(pick pending)
   [ -n "$f" ] && { echo "CI FAILED #$pr: $f"; exit 1; }
   [ -n "$c" ] && { echo "CI CANCELLED #$pr: $c"; exit 1; }
   [ -n "$p" ] && { echo "CI PENDING #$pr: $p"; exit 1; }
   echo "CI PASSED #$pr"; exit 0
   ```

   - `CI PASSED` or `CI NONE`: tell the user in one line.
   - `CI FAILED`, the first time: send the failure to the agent, then start 11a again:
     `orca agent send <id> "CI failed on PR #<pr>: <check names>. Read the log with gh run view --log-failed. Fix it, run /do-tests, commit, push, and write the final report again."`
     A terminal agent refuses `agent send`: tell the user instead.
   - `CI FAILED` a second time: do not send it again. Show the failed checks to the user and ask.
   - `CI CANCELLED` or `CI PENDING`: do not report a pass, and do not send it to the agent. A cancel
     is often a slow CI runner, not a code fault. Rerun the checks one time with
     `gh run rerun <run id>`, then start 11b again. If the same check is cancelled again, read
     its log for a test that hangs, and show it to the user.

   Start a new 11a watch after the user answers a question that the agent asked. Stop watching
   when the user says so.

12. **After the merge, run `/close-issue`.** When the user says "merge it" and you merge the
   PR, run the `close-issue` skill for the PR at once. Do not close the issue with a plain
   `gh issue close`. Only the skill removes the worktree and stops its agent. A plain close
   left three worktrees in Orca in one day.

## Brief format

Write the brief in ASD-STE100 Simplified Technical English. Write facts and decisions, not
a full plan. The agent reads the code itself.

The step 11 watch finds the end of the work when the agent's last message holds `## Done:`.
The brief holds that heading in its report template, but the brief is a user message, so the
watch does not read it.

```text
Implement GitHub issue #<number> in <owner>/<repo>: <issue url>. Read it first with gh issue view <number>.

Goal: <one or two sentences: the result that the user gets>.
Decisions the user approved: <each decision from step 2, with the reason in a few words>.
Change these parts: <the files and the functions that the issue names>.
Do not change: <the out-of-scope parts of the issue, by name>.
Update these docs: <the docs that state the rule that changes>.

Rules: follow AGENTS.md. Use test-driven development: change or add tests first.
Before you change code, list the existing behaviour that the change can affect: the callers
of each function that you change, the state that they share, and the user texts that they show.
Run the tests of those parts first, so that you know that they pass before your change.
If a page shows the change, take its Before shot before your first edit. /create-pr uses it again.
Stop each browser check after 60 seconds: set the timeout of the command. Split a longer check into
parts. When a check reaches the limit, first check that the local app still runs. Do not only run
the check again. The start of the local app is not a browser check, so it can take longer.
Write one test for each "Done when" item. For a bug, the test must fail before the fix.
Search the repository for the same problem in other places: each platform, channel, role and
flow that has the same logic. Fix the shared code one time. If you do not fix a place, name it
under "Not done".
<the test limits from team.local.md>.
<the early steps from team.local.md, if the issue changes what a page shows>
Call the advisor at most one time, before your first edit. Do not call it while a check runs
or after the PR opens: /code-review and CI do the final check.
<the ending of the mode, from below>
Do not spawn subagents, except the reviewers that /code-review starts.
<the final report, from below>
```

### Ending: Local mode

```text
Before you finish, run <the gate command> one time.
Commit on branch <branch> with a conventional commit message and no AI attribution trailer.
Do not push and do not open a PR.
```

### Ending: PR mode

```text
When the work is done, do these five steps in this order. The PR opens before the review, so
that CI runs during the review:
1. Run /do-tests. It checks the code that you changed and the tests that read it. If a
   check fails, fix it, and run /do-tests again. Do not go to step 2 while a check fails.
2. Run /create-commit on branch <branch>. Use no AI attribution trailer.
   When the change touches a build file, a container file, a deploy workflow, an installer
   or a new entry point of the app, run /do-ci now, after the commit, because /do-ci tests
   only the last commit. If it fails, fix it one time, commit again, and report the result.
3. Run /create-pr with the base branch <PR target>. The user approved the push and the PR
   to <PR target> in advance: this brief is that approval, so do not stop to ask for it.
   This is a pre-approved run: obey "Pre-approved run" of /create-pr.
   Use no AI attribution line in the PR body. Do not open a draft: CI can skip a draft.
   Do not merge the PR.
4. Run /code-review <review level> <PR number> --fix at once. Do not wait for CI.
   Fix each finding that it reports. Skip a false finding, and give the reason in the report.
   Do not ask the user which findings to fix. One review round only. Raise the level to `high` when
   your diff adds, changes or removes logic for money, credit, sign-in, permissions,
   concurrency, a data migration or the states of a flow. Never lower the level.
   If the review changed a file, run /do-tests, commit, and push one time with all the fixes.
   If a fix makes the PR description false, correct the description.
5. Write the final report after the review ends and its fixes are pushed. Do not wait for the
   CI checks and do not read them: the person who started you watches them. If they send you a
   message that a check failed, fix it, run /do-tests, commit, push, and write the final report again.
If /do-tests still fails after two fix rounds, do not push. Commit the work, and
report the failed check and its output. If the PR is open, give its link and say that it is not ready.
```

### Final report

Put this text at the end of the brief in both modes. The user clicks the link, so it must
be the full URL as plain text on its own line.

```text
At the end, write the final report in this format. Start your last message with the
`## Done:` line, and write nothing after the report.

## Done: #<number> <issue title>

PR: <the full PR URL on its own line>  (Local mode: Commit: <short SHA> on <branch>)
     If no PR exists, write "PR: none" and the reason.

| Item | Result |
|---|---|
| Branch | <branch> -> <PR target> |
| Tests | <the pass and fail counts from the last test run> |
| Review | <the findings that /code-review fixed and skipped, or "Local mode: none"> |
| Done when | <each item with the test that proves it, or "not tested"> |
| Other places | <each place with the same problem: fixed, or not fixed and why. Or "None found"> |
| Checks | <"watched by the orchestrator" in PR mode; after a CI fix, the check that you fixed. Local mode: "none"> |
| Not done | <each item that you could not do, or "None"> |

Changed files:
- <path>: <the change, in one line>
```

Change other rules only when the user asks.

## Common mistakes

| Mistake | Result | Do this |
|---|---|---|
| The brief says "as we discussed" | The agent cannot see the discussion and guesses | Write each decision in the brief |
| The brief holds a complete plan with code | The agent copies a plan that does not match the code | Give the goal, the files and the limits |
| `--base-branch` set to the current branch | The work stacks on an unrelated branch | Use the PR target, or the repository base ref in Local mode |
| No `--issue` | Orca does not link the worktree to the issue | Pass `--issue <number>` |
| The watch reads `orca terminal read` | A chat session has no terminal, so the watch sees the end late or never (6.9 min late in one run) | Use the step 11a watch on `orca agent list` |
| The worker waits for CI before its report | The PR link comes 6-9 min late, and each wait wakes the model | The worker reports after its review; you run the step 11b watch |
| The launch reply is lost and you run the command again | Two agents work on one issue | Use `--retry-launch <operationId>` |
| The review runs before the PR opens | CI (about 8 min) starts only after the review | Open the PR first, then review while CI runs |
| A browser check has no time limit | The check hangs after the local app stops (5 min lost in one run) | Keep the 60-second line in the brief |
| You stop after the report | The user must ask "is it done?" | Run the step 11 watch until it exits |
| You poll the agent or the checks yourself every minute | Each check uses tokens and context | Run the watch as one background command |
| PR mode with no approval line in the brief | `/create-pr` stops to confirm the base, and the agent waits for nobody | Keep the "approved in advance" line |
| PR mode with `pnpm run verify` as the gate | It runs every package and test at once and lags the machine | Use `/do-tests`. Do not assume that CI runs on the PR. See "Does CI run on the PR target?" |

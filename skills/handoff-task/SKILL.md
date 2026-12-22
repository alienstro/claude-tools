---
name: handoff-task
description: Use when the user wants a task with no GitHub issue built in its own Orca worktree by a new agent session. Takes the task from the user's message or this conversation, creates an Orca worktree and branch from the base branch, starts a Claude (or Codex) session there with a complete task brief, checks that the brief arrived, and watches the agent until it ends. By default the agent ends with /do-tests, /create-commit, /create-pr and /code-review medium --fix. The PR target is the branch that the user names, such as "pr to dev", or else the target from the conversation or the repository rules. "local" or "no PR" gives a local commit only. Use it when the user says "/handoff-task", "hand this off to another agent", "do this in a new worktree", "start a worker on this", "no issue needed", or "handoff and pr to dev" with no issue number, even if they do not say "Orca". When the user gives a GitHub issue number, use handoff-issue instead. For a written summary of this session, use handoff-summary instead.
---

# Hand off a task

Give one task with no GitHub issue to a new agent session in its own Orca worktree. The new
session knows nothing about this conversation. No issue holds the specification, so the brief
that you write is the only specification that the agent gets.

This is a full handoff. Report the worktree and the agent handle, then watch the agent until
it ends (step 9). The user must not need to ask "is it done?".

When the user gives a GitHub issue number, use the `handoff-issue` skill instead.

## Team values

Read `../handoff-issue/team.local.md` (the `team.local.md` file of the `handoff-issue` skill)
first, if it exists. It has one section for each repository: use only the section whose
`Repository` line names the current repository. A section holds the repository, the base
branch, the gate command, the test limits and the early steps for the brief. A
value in that file wins over an example in this file.

When the file does not exist, or names a different repository, read the `AGENTS.md` or
`CLAUDE.md` of the repository for the gate command and the test rules. Get the Orca repo id
from `orca repo list --json`. Ask the user for a value that you cannot find.

## Does CI run on the PR target?

Do not assume that CI checks the PR. Many repositories run CI only for a PR to the default
branch. Read `on.pull_request` in each file of `.github/workflows/` (or the CI file of the
host), and look for the PR target in `branches`. The workflow file wins over a sentence in
`team.local.md` or `AGENTS.md`.

When no workflow runs for the PR target, `/do-tests` is the only check before the merge. Say
this in the report of the handoff, so that the user knows it.

## Caution: a second session uses memory

Each new agent session uses its own memory and CPU. On a small machine, start a session
only when the user asks for it. Start one session for each task. Tell the user that a
second session runs.

## Caution: the new worktree does not have your local changes

Orca creates the worktree from the base branch on `origin`. The new agent does not see
uncommitted files, local commits or unpushed branches in this checkout. Before the handoff,
check whether the task needs such work. If it does, tell the user and ask how to continue,
for example to push the work first.

## Two modes

| The user says | Mode | The agent ends with |
|---|---|---|
| `/handoff-task <task>` | PR (default) | `/do-tests`, `/create-commit`, `/create-pr` to the PR target that you find, then `/code-review <review level> --fix` while CI runs |
| `/handoff-task <task> and pr to <branch>` | PR | The same steps, to `<branch>` |
| `/handoff-task <task> local`, "no PR" or "do not push" | Local | A local commit. No push, no PR |

PR mode is the default. A `/handoff-task` call is the approval to push and to open the PR,
so the agent must not stop to ask for it. Use the brief ending "PR mode" below.

### Find the PR target

You find the PR target before the handoff. The new agent cannot see this conversation, so
the brief must name the target. Take the first match in this order:

1. The branch that the user names, such as "pr to dev".
2. A target that the user stated earlier in this conversation for this work.
3. The rule of the repository in `AGENTS.md` or `team.local.md`. For example, work for one
   app goes to its own integration branch.
4. The repository base ref from `orca repo list` (`worktreeBaseRef`).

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

1. **Get the task.** Take it from the arguments, or from the work in this conversation. Write
   a short task title, one goal and a "Done when" list. If you cannot write the goal and the
   "Done when" list from what you know, ask the user one question before the handoff.
2. **Collect the context and the decisions.** List the facts that you found in this
   conversation, such as the file paths, the exact error strings and the steps that show the
   problem. List each decision that the user made, such as an approach that they approved or
   a question that they answered. The new session cannot see the conversation, so each fact
   and each decision goes in the brief.
3. **Resolve Orca.** Take the Orca repo id from `team.local.md`. If it is not there, or a
   command fails with "not found", run `orca repo list --json` and take the `id` of the row
   whose `path` is the repository. You do not need the `orca-cli` guide for this skill.
4. **Choose the names.**
   - Worktree name: a short kebab-case name for the task, such as `hide-console-conversations`.
   - Branch: `<prefix>/<worktree name>`. Take the prefix from the type of the task: `feat` for
     new behavior, `fix` for a bug, `chore`, `docs` or `refactor` for other work.
   - Base: the PR target from "Find the PR target". In Local mode, use the repository base
     ref from `orca repo list` (`worktreeBaseRef`). Pass `--base-branch` only when the base
     differs from `worktreeBaseRef`, or when the user asks for stacked work.
5. **Write the brief** in the format below. Save it to a file in the scratchpad, so that the
   shell does not change the quotes.
6. **Fetch the base and create the worktree:**

   ```bash
   git fetch origin <base branch>
   orca worktree create --repo id:<repoId> --name <worktree name> \
     --branch <branch> --comment "<task title>" --no-parent \
     --agent claude --prompt "$(cat <brief file>)" --json
   ```

   Use `--agent codex` when the user asks for Codex. Add `--model` and `--effort` only when
   the user names them. Do not pass `--issue`, because no issue exists. Keep `"`, `` ` ``
   and `$` out of the task title, because the shell reads them.
7. **Check the launch.** Read `result.launch` from the output:
   - `outcome.handle` is the agent handle.
   - `prompt.outcome` must be `journaled` or `handed-to-terminal`. Either value means that
     the brief arrived. Do not sleep and do not read the terminal to check it again.

   Then check one time that the agent exists and works (`state` is `working`):
   `orca agent list --worktree branch:<branch> --json | jq '.result.agents[] | {orcaSessionId, state}'`.
   A chat session has no terminal, so `orca terminal read` fails on it. Use `orca agent list`,
   `orca agent read <orcaSessionId>` and `orca agent send <orcaSessionId> "<text>"`.
   If the reply is lost, retry with `--retry-launch <operationId>`. Do not start a second
   agent.
8. **Report** to the user: the worktree path, the branch, the agent handle, and a short list
   of what the brief tells the agent to do. In PR mode, name the PR target and the rule that
   chose it, and say if CI runs for that target (see "Does CI run on the PR target?").
   Tell the user that the agent pushes and opens the PR by itself, and that you watch the CI
   checks after its final report (step 9). Tell the user not to merge before that report: the
   PR opens before its code review ends.
9. **Watch the agent, then the CI checks.** Do not stop after the report. Use the two watches
   of step 11 in `../handoff-issue/SKILL.md`, with the same rules:
   - 11a watches the agent by its `orcaSessionId` from step 7 and ends on `DONE`, `ASKS`,
     `STOPPED`, `QUIET` or `GONE`. Set `n` to the worktree name.
   - 11b watches the CI checks of the PR (PR mode only), and sends a failure to the agent one
     time.

   Relay the final report at `DONE` at once. Do not wait for CI to relay it. Do not poll the
   agent or the checks yourself. Stop watching when the user says so.

10. **After the merge, run `/close-issue`.** When the user says "merge it" and you merge the
   PR, run the `close-issue` skill for the PR at once. With no issue, it removes the worktree
   and stops its agent (steps 8 and 9). A merge with no `close-issue` run leaves the worktree.

## Brief format

Write the brief in ASD-STE100 Simplified Technical English. Write facts and decisions, not
a full plan. The agent reads the code itself. No issue exists, so the brief must hold the
whole specification: the goal, the context and the "Done when" list.

The step 9 watch finds the end of the work when the agent's last message holds `## Done:`.
The brief holds that heading in its report template, but the brief is a user message, so the
watch does not read it.

```text
Do this task in <owner>/<repo>: <task title>.
No GitHub issue exists for this task. Do not create one, and do not add a "Closes" line.

Goal: <one or two sentences: the result that the user gets>.
Context: <the facts from step 2: file paths, exact error strings, steps that show the problem>.
Done when:
- <one check that the user can see or run>
- <one more check>
Decisions the user approved: <each decision from step 2, with the reason in a few words>.
Change these parts: <the files and the functions to change>.
Do not change: <the out-of-scope parts, by name>.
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
<the test limits of the repository, from team.local.md or AGENTS.md>.
<the early steps from team.local.md, if the task changes what a page shows>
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
   The PR links no issue. Use no AI attribution line in the PR body. Do not open a draft: CI can skip a draft.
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

## Done: <task title>

PR: <the full PR URL on its own line>  (Local mode: Commit: <short SHA> on <branch>)
     If no PR exists, write "PR: none" and the reason.

| Item | Result |
|---|---|
| Branch | <branch> -> <PR target> |
| Done when | <each item with the test that proves it, or "not tested"> |
| Tests | <the pass and fail counts from the last test run> |
| Review | <the findings that /code-review fixed and skipped, or "Local mode: none"> |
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
| The brief says "as we discussed" | The agent cannot see the discussion and guesses | Write each fact and each decision in the brief |
| The brief has no "Done when" list | No issue holds the acceptance checks, so the agent decides when it is done | Write the "Done when" list in each brief |
| The task needs local work that is not pushed | The agent starts from `origin` and cannot find the work | Tell the user and ask before the handoff |
| The brief holds a complete plan with code | The agent copies a plan that does not match the code | Give the goal, the files and the limits |
| `--base-branch` set to the current branch | The work stacks on an unrelated branch | Use the PR target, or the repository base ref in Local mode |
| No "No GitHub issue exists" line | The agent can open an issue or add a `Closes` line that you did not want | Keep the line in the brief |
| The watch reads `orca terminal read` | A chat session has no terminal, so the watch sees the end late or never | Use the 11a watch of handoff-issue on `orca agent list` |
| The worker waits for CI before its report | The PR link comes 6-9 min late | The worker reports after its review; you run the 11b watch |
| The launch reply is lost and you run the command again | Two agents work on one task | Use `--retry-launch <operationId>` |
| The review runs before the PR opens | CI (about 8 min) starts only after the review | Open the PR first, then review while CI runs |
| A browser check has no time limit | The check hangs after the local app stops, and the agent waits | Keep the 60-second line in the brief |
| You stop after the report | The user must ask "is it done?" | Run the step 9 watch until it exits |
| You poll the agent or the checks yourself every minute | Each check uses tokens and context | Run the watch as one background command |
| PR mode with no approval line in the brief | `/create-pr` stops to confirm the base, and the agent waits for nobody | Keep the "approved in advance" line |
| PR mode with `pnpm run verify` as the gate | It runs every package and test at once and lags the machine | Use `/do-tests`. Do not assume that CI runs on the PR. See "Does CI run on the PR target?" |

---
name: ship-iterate
description: Use when the user wants to improve a product that already exists, often one that `ship-fast` made. Covers iteration, improvements, fixes, upgrades and optimization, and releases the next version. Runs one orchestrator and sandboxed `claude -p` workers in git worktrees with the same scripts, reviewers and gates as `ship-fast`, plus a baseline, before/after numbers and a regression check. Triggers on "/ship-iterate", "iterate on", "improve it", "make it better", "upgrade", "optimize", "next version", "v0.2". Not for a new product; use `ship-fast` for that.
---

# Ship iterate

This session is the orchestrator for one round of changes on a product that already exists.
It reuses `ship-fast`: read `~/.claude/skills/ship-fast/SKILL.md` first. Its sections "Ask no
questions", "Required steps" and "Rules for this workflow" apply here without change. Its
scripts, protocols and gates are the same ones.

The user's invocation of this skill is the user's permission to run sub-agents and workers.
Tell the user this in your first message.

The differences from `ship-fast`: the product has users or a release already, so each change
must keep what works. Each change starts from a measured baseline, and it shows a before/after
result.

## Step 0: Get what the run cannot make

Do the section "Start: get what the run cannot make" of `ship-fast` first. For example, a
local model needs Ollama on the host, and a new provider needs its API key. This is the only
question of the run.

## Step 1: Measure the baseline (no changes yet)

1. Read `PRODUCT.md`, `DESIGN.md`, the README "known issues" list, `reviews/` and the last
   release notes. Read the ADRs in `docs/adr/` if the repo has them.
2. Make the run branch `ship/<run>` from the default branch. Use the next version as `<run>`,
   such as `v0-2`.
3. Run these on `ship/<run>` and write the results to `reviews/baseline.md`:
   - The full test suite, lint and type check: the count of passes and fails.
   - `~/.claude/skills/ship-fast/scripts/release-check.sh <run> <product>`.
   - A screenshot of each main screen through the app's shot mode, into `reviews/before/`.
   - For an optimization: the metric itself, as the median of 3 runs. Examples: start time,
     bundle size, memory, latency or the model calls of one task.
   - For an upgrade: the outdated list, such as `npm outdated` or `pip list --outdated`.
4. A test that fails at the baseline is a finding, not a reason to stop.

## Step 2: Choose the changes

If the user named a change, such as "/ship-iterate add a local model integration", the round
has only that change and the missing items of `release-check.sh`. Write each other candidate
in `reviews/backlog.md`. Do not add more changes.

Choose each tool, library and pattern with the rule of `ship-fast` "Ask no questions": what
the user said, then what the repo uses, then what the official docs recommend, then the most
used option that is still maintained.

If the user named no change:

1. Collect the candidates in this order:
   1. What the user asked for.
   2. Each item that `release-check.sh` reports as missing. A required step that an earlier
      run skipped comes before each new feature.
   3. Failed tests, crashes and errors at the baseline.
   4. Open findings in `reviews/` and the "known issues" list.
   5. A fresh Intent `evaluate` and impeccable `critique` of the current app.
   6. Slow or large items from the baseline numbers, and outdated dependencies.
2. Choose up to 6 changes for this round. Prefer the changes that a user sees, and the
   changes that remove a risk. Write the rest in `reviews/backlog.md`.
3. Give each change one measurable "Done when", with its baseline value. Example: "Start time
   goes from 2.4 s to below 1.5 s." A change with no measurable result is not ready.
4. Write each choice and its reason in `PRODUCT.md` under `## Assumptions`. Do not ask.

## Step 3: Design first, if a change touches the UI

1. Change `design/` first, then render the PNGs again.
2. Run `~/.claude/skills/ship-fast/scripts/spawn-worker.sh review-design <run> opus`. The
   build role refuses to start until the design has a PASS. Each run needs its own PASS.
3. Keep the current tokens, the icon set and the patterns that users already know. Change
   them only when the user asked for a new look, or a reviewer finding needs it.

## Step 4: Build, review and merge

Follow Steps 2 to 4 of `ship-fast` (plans, builders, review, commit, merge) with these rules:

- Give each change its own part and plan. Put the baseline value and the target in the
  plan's "Done when".
- Each change that alters behavior adds or updates a test that fails without the change.
- An upgrade changes one dependency major version for each part. The worker reads the
  migration guide first and runs the full test suite.
- An optimization keeps the change only if the median of 3 runs reaches the target and no test
  fails. Otherwise drop the part and record the numbers in `reviews/backlog.md`.
- Keep the public interface: CLI flags, config files, file formats, API and saved data. A
  change that breaks one needs a migration and a line in the release notes.
- A part that fails review 3 times is cut from the round and goes to `reviews/backlog.md`.
- The worker sandbox reaches only the Anthropic API and the package servers. It cannot reach a
  local service, such as Ollama on `localhost`, a database or a device. So the worker tests
  against a fake of that service. Then the orchestrator runs the real check on the host after
  the merge, and writes the result in `reviews/after.md`. Never skip the real check. If the
  host cannot run it, such as a macOS app on a Linux host, write that in the report.

## Step 5: Check for regressions

On `ship/<run>`, after all merges:

1. Run the full test suite, lint and type check. The count of fails must not be higher
   than at the baseline. Each fail from the baseline that this round fixed is a win.
2. Measure each metric from Step 1 again. Write a before/after table to `reviews/after.md`.
   After a change that touches speed, run `bench` again. Compare the new run file with the
   last committed run file. If `bench` wrote the same path, read the old one with
   `git show HEAD:<path>`. Write both paths and the p50 and p95 of each in `reviews/after.md`.
3. Take the same screenshots into `reviews/after/`. Open each pair with the Read tool, and
   check that nothing broke on a screen that no change touched.
4. Run `evaluate` and `critique` again. Update `reviews/evaluate.md`, `reviews/critique.md`
   and `DESIGN.md`, as `ship-fast` Step 4 says.

## Step 6: Release the next version

1. Make again each launch asset and the launch video that shows a changed screen, as
   `ship-fast` Step 5 says. Then do the visual check.
2. Increase the version. Before 1.0, a new feature or a breaking change increases the minor
   number, and a fix increases the patch number.
3. Add the release notes to `CHANGELOG.md`: Features, Fixes, Performance (with the
   before/after numbers), Upgrades, and Breaking changes with their migration.
4. Update the README "known issues" list from `reviews/backlog.md`.
5. Run the `ship-verify` skill on the final tree. It checks every feature, not only the
   changed ones, so it also finds a feature that this round broke.
6. Run `release-check.sh <run> <product>`. Do each missing step until it passes.
7. Stop. Show the user the `RELEASE CHECK: PASS` line, the feature table of `ship-verify`, the before/after table, the release
   notes and the changed assets. Push, tag or publish only after the user says yes.

## Report

End with the output of `release-check.sh`. Then one table: each change, its before value,
its after value, its review verdict and its commit. Then the backlog for the next round.

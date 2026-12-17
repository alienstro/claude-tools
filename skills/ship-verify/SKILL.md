---
name: ship-verify
description: Use when the user wants proof that every feature of a product really works, before a release, or after `ship-fast` or `ship-iterate`. An agent that did not write the code lists each feature claim of the README and the app, the real app runs one end-to-end test for each, and a second agent judges the proof. `release-check.sh` refuses the release until this passes for the exact tree. Triggers on "/ship-verify", "does every feature work", "verify all features", "test it end to end", "prove the README". Not for one change or one issue; use `qa-verification` or `qa-e2e` for that.
---

# Ship verify

This session writes the tests and runs the gate. It does not judge the result: two separate
agents list the features and judge the proof. The rules "Ask no questions" and "Start: get
what the run cannot make" of `~/.claude/skills/ship-fast/SKILL.md` apply here.

`ship-fast` Step 6 and `ship-iterate` Step 6 run this skill before `release-check.sh`.

> **Caution:** The tests run the real product with the keys of `keys.env`. The script runs
> each test in an OS sandbox (`bwrap` on Linux, `sandbox-exec` on macOS): the test can write
> only its copy of the tree, its proof folder, `/tmp` and the package caches, and it cannot
> read the home folder. The network stays open, so give test keys with a spend limit. The
> script removes the key values from the saved logs and proof files.

## Step 1: Commit everything, then list the features

1. Commit all work on `ship/<run>`, including `reviews/` and `DESIGN.md`. The gate checks one
   exact tree. Each commit after the gate needs a new run of this skill.
2. Let a separate agent list the features. It reads the README, `PRODUCT.md`, the docs and the
   entry points of the code:

   ```bash
   ~/.claude/skills/ship-fast/scripts/spawn-worker.sh verify-list <run>
   ```

   It writes `~/.ship-fast/<repo>/<run>/verify.review/FEATURES.md`: one line for each feature,
   such as `F03 | The overlay shows where it will click | README.md:41 | updraft run "..."`.
   Do not edit this list. If a claim is wrong, change the README or the code, commit, and run
   `verify-list` again.

## Step 2: Write one end-to-end test for each feature

Write `verify/<id>.sh` for each line, such as `verify/F03.sh`, and commit them:

- The test runs the real product as a user does: the CLI, the shot mode, the app window or the
  Docker image. Never a fake, a mock or a unit test of the product.
- The script gets one argument: the proof folder. It saves the proof there: a screenshot of
  each screen, the command output, and the files that the feature makes.
- It ends with a check that can fail, such as a `grep` of the output or a compare of a file.
  It exits 0 only when the claim is true.
- A GUI test on a Linux host without a desktop uses a virtual screen, such as
  `xvfb-run -a -s "-screen 0 1440x900x24"`.
- If the host cannot run a feature, such as a macOS feature on Linux, the test prints the
  reason and exits 3. Add the feature to the README under "Not verified" with the reason.
- `verify/setup.sh` runs first, if it exists: install the product and its test tools there.
- The offline tests stay the CI default. The live tests are opt-in: an ignore attribute, a
  pytest marker or an env flag. A `verify/<id>.sh` test turns them on and runs them with the
  keys of `keys.env`.
- A feature that drives an external tool or service, such as a browser, an editor or an API,
  needs a live-test proof: the log of a live test, plus a frame in the proof folder when the
  tool has a screen. Never commit a screen recording.

## Step 3: Run the gate

```bash
~/.claude/skills/ship-fast/scripts/spawn-worker.sh verify <run>
```

The script runs each test from a clean copy of the committed tree, with a time limit of 15
minutes for each test. Then a separate agent reads each test, exit code, log and proof, and
gives each feature `PASS`, `FAIL`, `NO TEST` or `NOT CHECKABLE`. On `VERDICT: PASS`, the
script records the tree, and `release-check.sh` accepts it.

On `VERDICT: FAIL`, for each line:

- A bug: fix the code through a `ship-iterate` part, or yourself if the fix is a few lines.
- A weak test: make the test real.
- A claim that the product cannot keep: remove the claim from the README.

Commit, then run Steps 1 to 3 again. After 3 FAILs, remove each claim that still fails from the
README, list it under "Known issues", and run the gate once more.

## Report

Give the verdict line and the table of features with their status. Name each `NOT CHECKABLE`
feature and its reason.

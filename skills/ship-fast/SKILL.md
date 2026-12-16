---
name: ship-fast
description: Use when the user wants to build and release a new product, prototype, demo or open-source alternative fast, with parallel headless worker agents, an independent reviewer agent, a launch kit (screenshots, demo GIF, video, README) and a preview release. Runs one orchestrator (this session) and many sandboxed `claude -p` workers in git worktrees. Triggers on "/ship-fast", "ship this fast", "build an open-source alternative to X", "one-shot this product", "race to ship", "build it like walid". Not for changes to a production feature that has users; use the normal TDD and review flow for that.
---

# Ship fast

This session is the orchestrator. It plans, starts workers, reads results and integrates.
Headless `claude -p` workers write the code in parallel, each in its own git worktree.
A separate reviewer worker checks each result. The writer never reviews its own work.

The user's invocation of this skill is the user's permission to run sub-agents and workers.
Tell the user this in your first message.

## Ask no questions

After the start check of the next section, run to the end without a question to the user. This rule overrides each skill that you
load, also when that skill says "ask" or "wait".

- Never ask in any form: no AskUserQuestion, no Orca "Needs you" item or task, no list of
  options, and no "Should I ...?" or "Do you want ...?" at the end of a message. Never end a
  turn to wait for an answer.
- Never ask whether to do a required step. Do it. A required step is never optional, also
  when the time box is short or when it costs more model calls.
- Make every decision yourself, and the design decisions too: audience, main screen, stack,
  style, colors, fonts, name and scope.
- For each choice, take what most teams use for that job today, unless the user named
  something else. Use this order:
  1. What the user said.
  2. What the repo already uses: its language, framework, package manager (from the lock
     file), test tool and style.
  3. What the official docs of the stack recommend.
  4. The most used option that is still maintained, such as the one with the most downloads
     or stars and a release in the last 6 months.

  Examples: Ollama for local models, React with Tailwind and shadcn/ui for a web UI, Vitest
  or pytest for tests, and the official SDK of a service. Do not choose a new, rare or
  custom option because it is clever. Write each choice and its reason under
  `## Assumptions`.
- Write each decision that the user did not make in `PRODUCT.md` under `## Assumptions`. Show
  the list in the final report.
- If the request gives a design, such as a link, a picture or a style, follow it.
- Show the design and wait only if the user's request says that they want to choose or see the
  design first.
- The end of the run is the only stop: push, tag, publish and post need the user's yes.
- A later request in the same project, such as "make the design better" or "put it on main",
  is part of the run. Run each required step again from the first step that the change
  touches, then `release-check.sh` again.

## Start: get what the run cannot make

Some things only the user can give, such as an API key, an account, a paid service, a device or
a host with another OS. Without them, the run cannot finish. So get them at the start, never
in the middle:

1. Before any other work, read the request, `.env.example`, the config files and the code of
   the providers. List each key, account, service and device that the product needs to run
   and to pass `ship-verify`.
2. Check which ones exist already. A key exists if `~/.ship-fast/<repo>/keys.env` sets it.
   Check only that the name is set. Never print, read out or log the value.
3. If one is missing, ask once, in one message, for all of them. This is the only question of
   the run. Name each one, what it is for, and where to get it. Tell the user to write the
   keys into `~/.ship-fast/<repo>/keys.env` themselves, as `NAME=value` lines, and to run
   `chmod 600` on it. Ask for test keys with a spend limit, not the user's main keys.
   > **Warning:** Never ask the user to paste a key in chat. A key in chat stays in the
   > transcript and in the logs.
4. Wait for the answer, then check the names again. If the user says to skip one, continue
   without it: use a fake in the tests, and mark each feature that needs it as not verified,
   with the reason, in the README.

`spawn-worker.sh verify` loads `keys.env` for the tests. The worker sandbox cannot read it.

## Required steps

Never skip one of these. `scripts/release-check.sh` refuses the release while one is missing:

1. `PRODUCT.md`, and the design in `design/` with a reviewer PASS (Step 2).
2. A review PASS for each part before its merge (Step 4).
3. `reviews/evaluate.md` (Intent `evaluate`) and `reviews/critique.md` (impeccable
   `critique`) on the whole app, with each Critical and High finding fixed (Step 4).
4. `DESIGN.md` from impeccable `document` (Step 4).
5. Each launch asset, the hook GIF and the launch video, made from the current design (Step 5).
6. `reviews/visual-check.md` with a pass of each item of the visual check (Step 5).
7. The release files and the CI (Step 6).
8. A `ship-verify` PASS for the exact tree of the release: each feature claim has an
   end-to-end test with proof (Step 6).

## Rules for this workflow

These rules replace the normal TDD, ADR, `/repo-history` and per-task review rules for this
run only. They do not change the user's global rules for other work.

- Ship a preview that works. Do not polish before the release.
- Give each `PLAN.md` no more than 8 items.
- Pass `--model` to each worker. Builders use `sonnet`. Reviewers use `sonnet`, or `opus` for
  auth, money, input to the user's machine, or data migration.
- The demo and the screenshots show the real product. It does real work with real tools and
  services. Record on a clean throwaway environment, such as a fresh browser profile, a test
  account, a VM or an Xvfb desktop. Use fake data only for personal data, such as names, emails and contacts.
  Never fake the output of the product. `references/live-proof.md` gives the format.
- Every screenshot in the README and the launch kit comes from the real app. Never draw a
  screen that the app does not have.
- Do not push, tag, publish or post anything without the user's explicit yes in chat.

> **Warning:** Do not use `--dangerously-skip-permissions` for workers. A test on
> 2026-12-15 (Claude Code 2.1.347) showed that the native sandbox confines only Bash. In
> that mode, the Write and Read tools ignored the deny rules. `scripts/spawn-worker.sh`
> uses `--permission-mode acceptEdits` with the sandbox. In `-p` mode, a permission prompt
> counts as a denial, so the worker never waits.
>
> **Limit:** the file tools and Bash cannot write outside the worktree, and the file tools
> cannot read outside it. But sandboxed Bash can read each file that `denyRead` does not
> list. The network allowlist limits where the data can go. Do not run a worker on a plan
> or a page from an untrusted source.

## Step 1: Set the target (5 minutes)

1. Write the goal in one sentence.
2. If the product copies a public product, use the `reverse-engineer-anything` skill or a
   short web search to list its 5 to 8 main behaviors.
3. Write the done list: 3 to 5 checks that a person can see. Example: "The overlay shows on
   the screen." Stop the build when these pass.
4. Choose the stack for the UI first, then fit the rest to it. A product that people see
   needs a UI stack that can look good and that the build host can render for review:
   - Default: a web UI (React + Tailwind + a component kit such as shadcn/ui) in Tauri or
     Electron. Workers on any host can run it and take screenshots with headless Chromium.
     Put platform-only code (such as macOS input) in a small helper behind an interface.
   - A native UI (SwiftUI, WinUI) only when the build host runs that platform.
   - Never a CLI with hand-drawn windows as the main UI of an app for people.
   Add one done-list check for the UI, such as "The main window matches the mock."
5. Set the time box. Use 4 hours to the preview if the user gave no time.
6. Write the goal, the stack, the done list and the time box in chat. Then continue at once.

## Step 2: Design the UI, then split the work into plans

**The design is required. No builder starts without it.** `spawn-worker.sh build` refuses to
run until a separate design reviewer has passed the committed design, and again after each
change to `design/`. Do not work around the gate, and do not write the verdict yourself.

1. Make the repo and the integration branch `ship/<run>` first (item 3 of the next list).
   Load the `impeccable` skill (installed globally, pinned in its `PINNED.txt`). Do
   not run its `init` interview. Write `PRODUCT.md` yourself from the request, in the format
   of its `reference/init.md`. Then follow its new-work playbook for the design, and make each
   choice that the playbook gives to the user. The app itself is the main surface, not the
   README or the launch post. Only the product name is fixed.
   Use only one skill to direct the design: do not also load `frontend-design`.
   Write `design/tokens.css`: one accent color, one neutral scale, one font with real
   weights, a type scale, a spacing scale, one radius and one shadow. Pick an icon set
   (such as Lucide).
   Read "The UX Anti-Pattern Catalog" in `~/.claude/skills/intent/SKILL.md` before you
   design any confirm, consent, error or empty state.
2. Mock the real UI of the product, not a sample app that the product acts on. Write
   `design/screens/<name>.html` with the tokens and fake data, and render each one to
   `design/png/<name>.png` with headless Chromium. These five names are required: `main`,
   `empty`, `busy`, `error` and `confirm`. Add more screens if the product has them.
3. Run the visual check of Step 5 on the PNGs, and fix each finding of
   `impeccable detect design`. Then commit `PRODUCT.md` and `design/` on `ship/<run>`.
4. Start the design reviewer in the background. It checks the files and the detector, then a
   separate agent judges each PNG:

   ```bash
   ~/.claude/skills/ship-fast/scripts/spawn-worker.sh review-design <run> opus
   ```

   On `VERDICT: FAIL`, fix each line, render again, commit, and run it again. The next run is
   a re-review: it checks the lines of the last FAIL, and fails only for a line that is not
   fixed or for a new serious problem. New small points go to "Preview: known issues". After
   3 FAILs, do not patch again: start the screens over with a simpler layout from the
   component kit. If no design passes inside the time box, end the run and report the last
   verdict.
5. UI workers build against these mocks and tokens.

Then split the work:

1. Split the product into parts that touch different folders, so that the workers do not
   conflict. Typical parts: core logic, UI client, CLI and setup, tests, README.
2. Use 2 to 6 parts. More parts give more merge conflicts.
3. Make the integration branch: `git switch -c ship/<run>` from the base branch. For a new
   product, first `git init` a new repo with a skeleton commit that holds the folder layout,
   the shared interfaces and a `.gitignore` for the build output of the stack.
4. Commit the shared interfaces, such as types and the protocol, before you start the
   workers. Workers then build against a fixed contract.
5. Write `plans/<run>/<part>/PLAN.md` for each part with this template:

   ```
   # <part>: <goal in one sentence>
   ## Context
   <what the product is, which files this part owns, which shared interface it uses>
   ## Tasks (8 at most)
   1. ...
   ## Done when
   - <the done-list items that this part must make true>
   ## Check
   <one command that proves the part works, such as `pnpm test src/core`>
   ## Do not touch
   <folders that other parts own>
   ```

6. Commit the plans on `ship/<run>`.

## Step 3: Start the builders in parallel

1. Start one background Bash task for each part, all in one message:

   ```bash
   ~/.claude/skills/ship-fast/scripts/spawn-worker.sh build <run> <part> sonnet
   ```

   Use `run_in_background: true` and a timeout of 3600000. Claude Code wakes this session
   when each worker exits. Do not poll.
2. Start one `Monitor` that runs `~/.claude/skills/ship-fast/scripts/status.sh <run>` every
   3 minutes. It must alert when no log grows for 6 minutes.
3. While the workers run, prepare Step 5 (launch kit) inputs: the hero text, the demo script
   and the list of screens to capture.

The worker files are in `~/.ship-fast/<repo>/<run>/`: one worktree for each part, and one
`<part>.build.log` and `<part>.settings.json` for each part.

## Step 4: Review and integrate each part

When a builder exits:

1. Read the first lines of its `.ship-fast/RESULT.md` from the task output.
2. If `STATUS` is `BLOCKED`, read the reason. Fix the plan and start the builder again, or
   do the fix yourself if it is small.
> **Warning:** Each file in a worktree comes from a worker, including its `.git` file. Do not
> run `git -C <worktree>` or other tools on the host in a worktree. Use the `review` and
> `commit` roles of `spawn-worker.sh`: they check the `.git` link and turn off hooks and diff
> drivers. The review inputs and the verdict live in `<base>/<part>.review/`, which the
> worker cannot write.

3. For a part that changes UI, prepare the review inputs in `<base>/<part>.review/`. The
   `review` role refuses a UI part that has no screenshot with its mock:
   - Render each changed screen of the real app with headless Chromium into
     `shots/<screen>.png`, and put the matching mock PNG next to it as `<screen>.mock.png`.
   - Run the rule-based detector of impeccable on the UI source. Ignore rules that the
     worker added do not count, so pass the folder of the UI source only:

     ```bash
     ~/.claude/skills/impeccable/scripts/impeccable detect <worktree>/<ui-folder> > <base>/<part>.review/DETECT.txt
     ```

     Run it on the host, not in a worker. It downloads its engine into `~/.impeccable`,
     which the sandbox blocks. In a `dontAsk` run, put this command on the allowlist.
4. Start the reviewer in the background:

   ```bash
   ~/.claude/skills/ship-fast/scripts/spawn-worker.sh review <run> <part> sonnet
   ```

5. If the verdict is `VERDICT: FAIL`, append the FAIL lines to the plan under `## Fix`. Start
   the builder again. The next review is a re-review: it checks the last FAIL lines, and fails
   only for a line that is not fixed or a serious new problem. Allow two fix rounds. After a third FAIL, do not merge the part. Cut
   it from the preview, write it in the known issues, and continue with the other parts. If
   the product cannot run without it, write a smaller plan for it and start again.
6. If the verdict is `VERDICT: PASS`, run the plan's check command yourself in a sandboxed
   worker or a container, not on the host: a check command runs the worker's code. Read the
   file list in `<base>/<part>.review/DIFF.patch` and make sure that no build output
   (`__pycache__`, `node_modules`, `dist`) shows.
7. Commit through the script, then merge into `ship/<run>`:

   ```bash
   ~/.claude/skills/ship-fast/scripts/spawn-worker.sh commit <run> <part> "feat(<part>): <goal>"
   git merge --no-ff ship/<run>--<part>
   ```

   The `commit` role refuses to commit without a `VERDICT: PASS` in the review folder.

8. On a merge conflict, use the `resolving-merge-conflicts` skill.
9. After all parts merge, run the done list yourself on `ship/<run>`. Fix small gaps in this
   session. Do not start a new worker for a fix of a few lines.
10. Run the UX reviews of the whole app before Step 5. Both are required:
    - The `evaluate` skill (Intent): a heuristic review and anti-pattern check. Write its
      findings to `reviews/evaluate.md`.
    - The `critique` command of `impeccable`: the visual design. Write its findings to
      `reviews/critique.md`.

    Fix each Critical and High finding, then run the review again. Make the first line of
    each file exactly `OPEN CRITICAL/HIGH: 0` only when the last run found none. Put the
    Medium and Low findings in "Preview: known issues".
11. Run the `document` command of `impeccable` to write `DESIGN.md` from the final code.
    Commit `reviews/` and `DESIGN.md` on `ship/<run>`.

## The release format

Read `references/freefall-release-kit.md` before Step 2. It records the release format of
`walidboulanouar/freefall`: the README order, the `Makefile` targets, the asset names, the
safety files, the CI and the launch post. Steps 2, 5 and 6 follow it. Also read
`references/live-proof.md`: the live demo, the measured benchmarks, the opt-in live tests and
the extra release files. Plan a `shots` part and a `release-files` part in Step 2, so that
workers build the shot mode, the `bench` command, the `Makefile`, `CONTRIBUTING.md`,
`SECURITY.md`, `.env.example`, the live-proof files and the CI in parallel with the product.

## Step 5: Make the launch kit (on the host)

> **Caution:** The launch kit runs on the host, not in a worker. The sandbox blocks screen
> recording and app windows.

> **Caution:** Close private windows and sign out of personal accounts before you record. Use
> a clean throwaway environment, and show fake data only in place of personal data.

> **Warning:** Do not draw assets with Pillow, canvas primitives or plain shapes. A run on
> 2026-12-15 made placeholder art that way: hollow-square icons, clipped boxes, missing
> glyphs and 6 px text. Design each asset as an HTML/CSS page and render it with headless
> Chromium (Playwright) at `deviceScaleFactor: 2`.

Before you make any asset:

1. Use `design/tokens.css` from Step 2 for every asset page. Do not make a second set.
2. Use the icon set from Step 2 for every icon. Never use a text glyph or an emoji as an
   icon.
3. Take the app windows from the real app, rendered at 1x size, then frame them. Never
   shrink a whole screen so far that its text is below 12 px at the README width.

Make these assets. Reuse the existing skills:

| Asset | How |
|---|---|
| App screenshots, light and dark | The app's own shot command if it has one, such as a `--shot NAME` flag or a self-shot module. Otherwise the `do-screenshots` skill |
| Hook GIF | Run `bench` first. Record a live capture of the real product on the clean environment, then convert it with `ffmpeg`. The caption names the apps and at least one measured number from a `runs/` file |
| Launch video | The `hyperframes` skill, made from the screenshots and the demo script |
| Hero image and "how it works" diagram | The `archify` or `stack-diagram` skill |

Name the files as section 4 of `references/freefall-release-kit.md` says. Make at least the
logo (dark and light), the README hero (dark and light), the "how it works" and "compared"
cards, 2 to 4 app screenshots, and one hook GIF under 1 MB.

### Visual check (a gate, like the code review)

Open each PNG and one frame of each GIF with the Read tool. Check each item:

- No element touches or crosses the image edge. All boxes are inside a 64 px margin.
- No text overflows its box. No missing-glyph boxes (`▯`) appear.
- The smallest text is 12 px or more when the image shows at 800 px wide.
- The icons are real icons, not squares, circles or letters.
- The image uses only the tokens: one accent color, not a rainbow of outlines.
- The GIF is at least 720 px wide, and no label is cut off.
- `impeccable detect assets/src` reports no finding.

Fix and render again until every item passes. Write `reviews/visual-check.md` with the first
line `VISUAL CHECK: PASS` and one line for each image that you checked. Then continue with
Step 6. After each change to `design/`, make the assets and the launch video again from it.
Put the hero, one card and one GIF frame in the final report.

## Step 6: Prepare the release

1. Write the README in the order of section 2 of `references/freefall-release-kit.md`. Add
   a "Preview: known issues" list in the "Roadmap" section. Run `bench`, and add the
   "Measured benchmarks" table and the platform status of `references/live-proof.md`. Link
   each number to its `runs/` file and to the hardware line.
2. Check that the `Makefile` (section 3), the safety files (section 5) and the CI
   (section 6) exist and work. Run `make help`, `make demo` and `make test` yourself.
3. Run the `ship-verify` skill (`~/.claude/skills/ship-verify/SKILL.md`) on the final tree.
   Then run the release gate. On `RELEASE CHECK: FAIL`, do each missing step, then run it again:

   ```bash
   ~/.claude/skills/ship-fast/scripts/release-check.sh <run> <product>
   ```

4. Make a release branch from `ship/<run>`. Squash only on that new branch or in a new
   public repo, never on an existing shared branch:

   ```bash
   git switch -c release/v0.1.0 ship/<run> && git reset --soft <base> && git commit -m "<product> v0.1.0 (preview)"
   ```

5. Draft the launch post in chat with the structure of section 8 of
   `references/freefall-release-kit.md`. Use the real build time from the commit log.
6. Stop. Show the user the release branch, the `RELEASE CHECK: PASS` line, the assets and the
   post draft. Push, tag, make the repo public or post only after the user says yes. Never
   push a branch that does not pass `release-check.sh`, also when the user asks for a push.
   Do the missing steps first, then push. Skip them only if the user says "push anyway".

## Step 7: Clean up

After the release, remove the worktrees and the worker branches:

```bash
git worktree list | grep "/.ship-fast/.*/<run>/" | awk '{print $1}' | xargs -n1 git worktree remove --force
git branch --list 'ship/<run>--*' | xargs git branch -D
```

Keep `plans/<run>/` in the repo. It records what the workers built.

## Report

End with the output of `release-check.sh`. Then one table: each part, its result, its review verdict and its commit. Then list the
done-list checks with pass or fail, and the open items for the "known issues" section.

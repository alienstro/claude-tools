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

## Rules for this workflow

These rules replace the normal TDD, ADR, `/repo-history` and per-task review rules for this
run only. They do not change the user's global rules for other work.

- Ship a preview that works. Do not polish before the release.
- Give each `PLAN.md` no more than 8 items.
- Pass `--model` to each worker. Builders use `sonnet`. Reviewers use `sonnet`, or `opus` for
  auth, money, input to the user's machine, or data migration.
- Use fake sample data in all code, screenshots and videos.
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
5. Set a time box with the user. The default is 4 hours to the preview.
6. Show the goal, the stack, the done list and the time box to the user. Continue when the
   user agrees.

## Step 2: Design the UI, then split the work into plans

Do the design before any UI worker starts. Workers that build UI with no mock make ugly UI.

1. Load the `impeccable` skill (installed globally, pinned in its `PINNED.txt`). Run its
   `init` step to write `PRODUCT.md`, then follow its new-work playbook for the design.
   Use only one skill to direct the design: do not also load `frontend-design`.
   Write `design/tokens.css`: one accent color, one neutral scale, one font with real
   weights, a type scale, a spacing scale, one radius and one shadow. Pick an icon set
   (such as Lucide).
   Read "The UX Anti-Pattern Catalog" in `~/.claude/skills/intent/SKILL.md` before you
   design any confirm, consent, error or empty state.
2. Write one static HTML mock for each screen in `design/screens/<screen>.html`, with the
   tokens and fake data. Cover the main window, the empty state, the busy state, an error
   and the confirm step. Render each mock to a PNG with headless Chromium.
3. Run the visual check of Step 5 on the mock PNGs. Show them to the user if the user is
   present. In an unattended run, write them into `REPORT.md` for review.
4. Commit `design/`. UI workers build against these mocks and tokens.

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

3. For a part that changes UI, prepare the review inputs in `<base>/<part>.review/`:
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
   the builder again. Allow one fix round. After a second FAIL, ask the user.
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
10. Run one UX review of the whole app before Step 5: the `evaluate` skill (Intent) for a
   heuristic review and anti-pattern check, and `impeccable` `critique` for the visual
   design. Fix each Critical or High finding. Put the rest in "Preview: known issues".

## The release format

Read `references/freefall-release-kit.md` before Step 2. It records the release format of
`walidboulanouar/freefall`: the README order, the `Makefile` targets, the asset names, the
safety files, the CI and the launch post. Steps 2, 5 and 6 follow it. Plan a `shots` part
and a `release-files` part in Step 2, so that workers build the shot mode, the `Makefile`,
`CONTRIBUTING.md`, `SECURITY.md`, `.env.example` and the CI in parallel with the product.

## Step 5: Make the launch kit (on the host)

> **Caution:** The launch kit runs on the host, not in a worker. The sandbox blocks screen
> recording and app windows. Close private windows first, and use only fake data on screen.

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
| Demo GIF | Record the demo on a fake backdrop, then convert it with `ffmpeg` |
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

Fix and render again until every item passes. Show the user the hero, one card and one GIF
frame before Step 6. Do not push assets that the user has not seen.

## Step 6: Prepare the release

1. Write the README in the order of section 2 of `references/freefall-release-kit.md`. Add
   a "Preview: known issues" list in the "Roadmap" section.
2. Check that the `Makefile` (section 3), the safety files (section 5) and the CI
   (section 6) exist and work. Run `make help`, `make demo` and `make test` yourself.
3. Make a release branch from `ship/<run>`. Squash only on that new branch or in a new
   public repo, never on an existing shared branch:

   ```bash
   git switch -c release/v0.1.0 ship/<run> && git reset --soft <base> && git commit -m "<product> v0.1.0 (preview)"
   ```

4. Draft the launch post in chat with the structure of section 8 of
   `references/freefall-release-kit.md`. Use the real build time from the commit log.
5. Stop. Show the user the release branch, the assets and the post draft. Push, tag, make
   the repo public or post only after the user says yes.

## Step 7: Clean up

After the release, remove the worktrees and the worker branches:

```bash
git worktree list | grep "/.ship-fast/.*/<run>/" | awk '{print $1}' | xargs -n1 git worktree remove --force
git branch --list 'ship/<run>--*' | xargs git branch -D
```

Keep `plans/<run>/` in the repo. It records what the workers built.

## Report

End with one table: each part, its result, its review verdict and its commit. Then list the
done-list checks with pass or fail, and the open items for the "known issues" section.

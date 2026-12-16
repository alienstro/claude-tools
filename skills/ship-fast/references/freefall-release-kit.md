# Release kit: the freefall format

This file records the release format of `walidboulanouar/freefall` (MIT, v0.1.0, 2026-12-15).
Use it as the model for each ship-fast release. Copy the structure, not his text.

Source: https://github.com/walidboulanouar/freefall (README.md, CONTRIBUTING.md, SECURITY.md,
`.github/workflows/ci.yml`, `.env.example`, `Makefile`, `app/Sources/FreefallApp/Shots.swift`,
`app/Sources/FreefallClient/UI/DemoStage.swift`). Read again with `gh api` if the details matter.

## 1. Repo files at v0.1.0

| File | Purpose |
|---|---|
| `README.md` | The sales page and the manual. About 350 lines |
| `Makefile` | One-word entry points, with a `help` target that lists them |
| `scripts/install.sh` | One command that installs everything. `make app` and CI both call it |
| `.github/workflows/ci.yml` | A clean install, tests, build and a secret scan on each push |
| `CONTRIBUTING.md` | Setup in 3 commands, numbered safety rules, "how to add a provider" |
| `SECURITY.md` | Private report path, "What the project guarantees", "What you should know" |
| `.env.example` | Each key empty, with a comment that says keys are never written to disk |
| `LICENSE` | MIT |
| `assets/` | Logos, hero images, feature cards, app screenshots and one hook GIF |
| `tests/` | Offline tests: fake providers, mock transport, synthetic frames |

`live-proof.md` adds more release files: the PR template, the field report template, the
product `SKILL.md`, `llms.txt`, `glama.json` for an MCP product, and `runs/`.

## 2. README order

Keep this order. Each section is short and starts with the most useful fact.

1. **Logo** in an `<h1 align="center">` with a `<picture>` that has dark and light sources.
2. **Badges**: CI status, license, platform (such as "macOS 14+").
3. **Pitch** in one bold centered line: "<category claim>. <3-word hook>."
4. **Hook GIF**, centered, about 420 px wide, with a full-sentence `alt` text.
5. **One paragraph**: what it is, which models or platforms it works with, and why it is
   different.
6. **"Try it in 60 seconds"**: the requirements in one line, then 3 commands (`git clone`,
   `make app`, `open`). Then a "terminal only" block with `make demo` (no key) and
   `make doctor`.
7. **"How it works"**: one image, then a mermaid flowchart of the main loop.
8. **"Features"**: a hero image (dark and light), then bold-lead bullets:
   `- **Short claim.** One sentence of proof.`
9. **"Command line"**: the main commands, each in its own short code block.
10. **Product-specific sections**, such as modes, permissions and the app. Use tables with
    the columns "What it does" and "Why".
11. **"Use it from other agents (MCP)"**: the start command, client config snippets (TOML,
    JSON) and a tool table.
12. **"Use any model"**: a table that maps a `vendor:model` string to its backend.
13. **"Why it feels fast"**: 3 to 4 bold-lead bullets with one real measured number.
14. **"<Product> compared"**: one comparison image and a table against the product that it
    copies and one more competitor. Rows: open source, models, platforms, price. Add
    "Details for other products as of <month year>."
15. **Reference section**, such as the command grammar.
16. **"Safety"**: bold-lead bullets for the defaults, the kill switch, user input that wins,
    confirmations, no telemetry and local-only servers. Link `SECURITY.md`.
17. **"FAQ"**: 5 to 8 bold questions about keys, data, control, requirements and errors.
18. **"Roadmap"**: 3 to 5 bullets.
19. **"Contributing"**: one line, a link to `CONTRIBUTING.md` and `make test`.
20. **"License"**, with credits for third-party models or code.

> **Caution:** His pitch says "The #1 open-source alternative to OpenAI Skydive". Do not
> write "#1" or "best" unless you can prove it. Use "An open-source alternative to X" and
> put "X" only if it is a fair, current comparison. Use other products' names only to
> compare, never in a logo or as your product name.

## 3. Makefile targets

| Target | What it does |
|---|---|
| `make help` | Lists the targets with one plain line each. This is the default target |
| `make app` | Installs everything and builds the app with one command |
| `make app-debug` | The same, with a faster debug build |
| `make demo` | A safe run with a scripted fake model. It needs no key and no network |
| `make doctor` | Checks permissions, keys and models, and tells the fix in plain words |
| `make test` | All tests. CI runs the same targets |
| `make clean` | Removes the local environment and the build output |

Put a one-line comment at the top: everything stays inside this folder.

## 4. Assets

Name each file `assets/<product>-<kind>-<name>[-dark|-light].<ext>`:

| Kind | Files |
|---|---|
| `logo` | `logo-dark.png`, `logo-light.png` |
| `readme-hero` | `readme-hero-dark.png`, `readme-hero-light.png` |
| `feature` | `feature-how-it-works.png`, `feature-modes.png`, `feature-compare.png` |
| `app` | `app-popover-dark.png`, `app-onboarding-light.png`, `app-states-dark.png`, `app-confirm-light.png` |
| `hook` | `hook-talk-small.gif` (under 1 MB) |

Make app screenshots with code, not by hand:

- **Shot mode.** The app takes a flag such as `--shot NAME`. It renders one window with
  sample data, with no personal data, no network, no microphone and no prompts. The script then captures
  only that window, for example with `screencapture -l <window id>` on macOS.
- **Demo stage.** Freefall uses a fixed fake backdrop for the hook GIF. Ship-fast does not:
  record the hook GIF live on a clean throwaway environment, as `live-proof.md` says.
- **Check against the mock.** The shot mode lets an agent compare each window with the
  design mock.


His images look good because the app screenshots are real SwiftUI windows, and the cards
use real type, icons, shadows and blur. When the product has no real UI yet, or the host
cannot run it (for example a macOS app on a Linux host), build the UI as an HTML/CSS mock
and render it with headless Chromium. Never draw it with image primitives.

## 5. Safety files

- `CONTRIBUTING.md` rules: tests stay offline, the safe mode stays the default, no vendor
  SDKs if thin HTTP clients work, no telemetry, exact version pins with a reason, no secrets
  in code, tests, fixtures or history.
- `SECURITY.md`: a private report path, then a list of guarantees, then what data leaves
  the machine and how to limit it.
- `.env.example`: one empty line for each key, grouped as required and optional, with a
  comment that the program reads keys at call time and never writes them to disk.

## 6. CI

- Trigger on a push to `main`, on pull requests, and by hand.
- `permissions: contents: read` and a `concurrency` group that cancels old runs.
- Pin each action to a commit SHA with the version in a comment.
- Steps: print the toolchain versions, run the one-command install, run the tests, build
  all products, run a secret scan.
- Set a `timeout-minutes` value.

## 7. Commit and release pattern

- **First commit:** the whole working product, with the message
  `<Product> v0.1.0: <one-line description>`.
- **Follow-up commits within hours:** "Add launch visuals", "Add the native app", then
  fixes, each with a plain title that says what changed.
- No AI attribution lines in commits.
- `pyproject.toml` or `package.json`: version `0.1.0` and the author "<Product> contributors".

## 8. Launch post

He posted on LinkedIn on the same day. The structure:

1. **Hook:** how fast you built it and which product it is an alternative to.
2. **Why:** one line about the wish to be early.
3. **How:** the models or tools you used, and an honest note that the code is rough.
4. **Introduce the product** by name on its own short line.
5. **What it does** in 2 short lines.
6. **4 to 6 dash bullets** of features.
7. **One finding from the build**, with one measured number.
8. **Honest status:** it is early, and what you will improve in the next days.
9. **Close:** you chose to ship today, the link, and a request for a star.

Write in lower case and short lines if that is your own voice. Do not copy his sentences.

> **Caution:** Only claim a build time that is true. Do not write "30 minutes" if the work
> took a day. Readers check the commit history.

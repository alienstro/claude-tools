# Claude tools

These are my custom tools for [Claude Code](https://claude.com/claude-code): skills and my global `CLAUDE.md`.

```text
claude-tools/
├── skills/     One folder for each skill, with a SKILL.md file. Install into ~/.claude/skills/.
└── claude-md/  My global CLAUDE.md and the RTK.md that it imports. Install into ~/.claude/.
```

## Install

Clone the repository one time:

```sh
git clone https://github.com/alienstro/claude-tools.git
```

Copy one skill:

```sh
cp -R claude-tools/skills/create-commit ~/.claude/skills/
```

Copy all skills:

```sh
cp -R claude-tools/skills/. ~/.claude/skills/
```

## Skills

| Skill | What it does |
| --- | --- |
| `branch-out` | Starts a `feat/<name>` branch from the base branch and keeps the uncommitted changes. |
| `create-commit` | Stages the changes and writes a plain-language conventional commit. |
| `create-pr` | Opens a pull request with an ELI5 paragraph, a short summary, a behaviour table and a size table. |
| `edit-pr` | Rewrites the title and the description of a pull request in the same format. |
| `create-issue` | Opens a GitHub issue in a team format and sets the type, the labels and the project fields. |
| `close-issue` | Links a PR to its issue, closes the issue after the merge, and sets the board status to "For Testing" when the fix is on the deploy branch. |
| `issues-version` | Sets the release version on shipped issues and moves them out of the testing columns. |
| `create-release-notes` | Drafts the release notes for the next release from the PRs since the last tag. |
| `do-tests` | Runs the checks for the changed code and the tests that read it, or the full gate, with memory limits. |
| `do-ci` | Runs the CI workflow steps on a clean copy of the last commit, as the CI runner does. |
| `do-screenshots` | Takes a headless Playwright screenshot of a UI change and reports it in a table. |
| `qa-verification` | Checks a change through the real user workflow and records the evidence. |
| `qa-stories` | Writes user stories for a branch and proves each story live with screenshots. |
| `qa-explore` | Explores a whole page, a flow or the app for bugs and things to improve, and reports each with proof. |
| `qa-e2e` | Tests one issue or a board column end to end on a live environment and posts the results. |
| `qa-issue-ui` | Checks a fixed issue on a staging site in a real browser and blocks each write request. |
| `qa-issue-api` | Checks a backend fix on staging with real read-only requests and reports the proof. |
| `qa-orca-browser` | Tests a fixed issue on staging in the Orca built-in browser, posts the proof on the issue and ticks each checklist box that passed. |
| `test-steps` | Writes short manual test steps for an issue or a PR in simple words. |
| `show-bug` | Shows a bug as one picture, with the wrong result beside the correct result, and explains it in simple words. Needs Pillow. |
| `verify-workflows` | Proves that a feature works across real systems, not only mocks. |
| `handoff-summary` | Writes a handoff document so that a new session can continue the work. |
| `handoff-issue` | Starts a new agent session on a GitHub issue in its own Orca worktree. |
| `handoff-task` | Starts a new agent session on a task with no issue in its own Orca worktree, and watches it. |
| `explain-video` | Explains a topic, a code path, a PR or a doc as a narrated video with captions, in simple words. Needs the HyperFrames skills and a Fish Audio key and voice in `FISH_API_KEY` and `FISH_VOICE_ID`. |
| `security-scan` | Reviews a PR, a branch or a commit for exploitable security bugs, traces each one from source to sink, and reports a fix. |
| `writing-maintainable-code` | Applies DRY, SOLID, and reusability, maintainability, testability and scalability. |
| `ship-fast` | Builds and releases a new product fast: one orchestrator session plans the work, sandboxed `claude -p` workers build the parts in parallel git worktrees, a separate agent reviews each part, then the skill makes a launch kit and a local preview release. Needs the design skills below. |
| `ship-iterate` | Improves a product that exists, often one that `ship-fast` made: it measures a baseline, chooses up to 6 changes (fixes, improvements, upgrades, optimizations), builds them with the `ship-fast` workers, reviewers and gates, checks for regressions with before/after numbers, and prepares the next version. Needs `ship-fast`. |
| `ship-verify` | Proves that every feature works before a release: one agent lists each feature claim of the README and the app, the real app runs one end-to-end test for each with proof, and a second agent judges the proof. `release-check.sh` refuses the release until it passes for the exact tree. Needs `ship-fast`. |

### Design skills for `ship-fast`

`ship-fast` uses three third-party skills for the design and the UX review. This repository does not copy them. Install each one at the pinned commit, and copy only its Claude Code skill folder:

| Skill | Source | Pinned to | Use in `ship-fast` |
| --- | --- | --- | --- |
| `impeccable` | [pbakaus/impeccable](https://github.com/pbakaus/impeccable) (Apache-2.0) | v4.13.16, commit `0e59f0d`, folder `.claude/skills/impeccable` | Directs the design, and `impeccable detect` checks the UI with fixed rules |
| `intent` | [ghaida/intent](https://github.com/ghaida/intent) (CC0-1.0) | v1.7.6, commit `1c89261`, folder `skills/intent` | Holds the catalog of 57 UX anti-patterns that the reviewer checks |
| `evaluate` | [ghaida/intent](https://github.com/ghaida/intent) (CC0-1.0) | v1.7.6, commit `1c89261`, folder `skills/evaluate` | Runs the UX review of the whole app before the release |

Caution: `impeccable` downloads a compiled engine from its GitHub releases on the first run, and it checks the engine against a pinned SHA-256. The engine has an optional usage report. Turn it off before an unattended run:

```sh
~/.claude/skills/impeccable/scripts/impeccable telemetry off
```

### Team values

`create-issue`, `issues-version`, `handoff-issue`, `handoff-task`, `qa-e2e`, `qa-explore`, `qa-issue-api`, `qa-issue-ui` and `qa-stories` need the values of your team: the owner, the repository, the project board and its ids. Put these values in a `team.local.md` file in the skill folder. The skill reads this file first. When the file does not exist, the skill asks you for the values.

`do-screenshots` reads `references/<repo>.local.md` for the steps that start your app. `qa-issue-ui` and `qa-issue-api` read `references/<project>.local.md` for the site URLs, the write paths and the safe test data. `qa-orca-browser` reads `references/<site>.local.md` for the staging URL, the test account and the evidence place.

`close-issue` reads an optional `team.local.md` for the deploy branch and the other repositories whose leftover worktrees it removes.

Git ignores each `*.local.md` file, so your private values stay on your machine.

## Global `CLAUDE.md`

`claude-md/CLAUDE.md` holds my rules for each project: the writing style (ASD-STE100), the skill use, the docs lookup, the file reads, the git attribution, the background watch, the code comments and the ADRs. It imports `RTK.md` with `@RTK.md`.

Caution: the next command overwrites your own `~/.claude/CLAUDE.md`. Save a copy first.

Install:

```sh
cp claude-tools/claude-md/CLAUDE.md claude-tools/claude-md/RTK.md ~/.claude/
```

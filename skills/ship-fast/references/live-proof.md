# Live proof: show the real product with real tools

This file records the "live proof" format of `lymvista/DeskDive`. Use it with
`freefall-release-kit.md` for each ship-fast and ship-iterate release. Copy the structure, not
the text.

Source: https://github.com/lymvista/DeskDive (README.md, CONTRIBUTING.md,
`tests/live_suite.rs`, `.github/`). Read again with `gh api` if the details matter.

A reader trusts a product that works in front of them. Fake data and a fake backdrop show only
a picture of the product. Live proof shows the real product doing real work with the real
third-party tools and services that a user has.

## The 8 points

1. **Live hook GIF.** The hook GIF is a capture of the product that drives real apps, such as
   Google Chrome and Excalidraw. The caption names the setup and real measured numbers, such
   as "10.74 ms Stop ack, 15.89 ms Cancel ack" and "1440x900, 30 fps, 284 frames".
2. **Measured benchmarks.** The README has a "Measured benchmarks" table. Each row gives the
   setup, the sample size `n`, and p50 and p95. One hardware line under the table gives the
   CPU, the GPU, the OS, the kernel and the driver. Each number comes from the product's own
   `bench --output runs/...` command.
3. **Opt-in live tests.** The offline tests run in CI. A live test is opt-in, such as
   `#[ignore = "requires a live DeepSeek account"]`. A live test never sends the desktop, the
   microphone or the tool output off the host.
4. **Honest platform status.** The README marks each platform as "live-tested" or
   "feature-gated / in development". It also says what the product cannot do there yet.
5. **PR verification.** The PR template has a "Verification" section: the result on real
   hardware, the automated test commands and their results, and "Unverified". It also asks
   the author to disclose AI help.
6. **Field reports.** A `platform_field_report.yml` issue template collects results from users
   on real hardware.
7. **Agent files.** The repo ships an agent skill for the product (`skills/<product>/SKILL.md`)
   and `llms.txt`. A product with an MCP server also ships `glama.json`.
8. **Safety stays.** The product's own overlay or HUD is not in the captures. A destructive
   action needs a physical Confirm. Nobody commits a screen recording.

## How to apply it to any product

### The demo and the screenshots

- Run the real product on a clean throwaway environment: a fresh browser profile, a test
  account, a VM or an Xvfb desktop.
- Let the product do real work with real tools and services, such as a real browser, a real
  editor or a real API with a test account.
- Use fake data only for personal data: names, emails and contacts. Never fake the output of
  the product.
- Exclude the product's own overlay from the capture if it covers the work.

> **Caution:** Close private windows and sign out of personal accounts before you record. A
> capture shows each window and each notification on the screen.

### Benchmarks

- Give the product a `bench` command or a `scripts/bench` script. It writes
  `runs/<date>/<name>.json` with the setup, `n`, p50, p95 and the hardware line.
- Commit the run files. Link each README number to its run file and to the hardware line.
- `release-check.sh` refuses a release whose README has a "Measured benchmarks" section and no
  `runs/` link, or a `runs/` link to a file that the branch does not have.
- After a change that touches speed, run `bench` again and compare with the last run file.

### Tests

- The offline tests stay the CI default. They need no key and no network.
- Mark each live test as opt-in: an ignore attribute in Rust, a pytest marker such as
  `@pytest.mark.live`, or an env flag such as `LIVE=1`.
- `ship-verify` runs the live tests on the host with `keys.env`. A feature that drives an
  external tool needs a live-test proof: the log, plus a frame in the proof folder when the
  tool has a screen.

### Release files

Add these files to the files of section 1 of `freefall-release-kit.md`:

| File | Content |
|---|---|
| `.github/pull_request_template.md` | A "Verification" section: real hardware result, test commands and results, "Unverified", and an AI-help disclosure |
| `.github/ISSUE_TEMPLATE/platform_field_report.yml` | A form for real-hardware results: platform, OS, hardware, version, what worked, what failed, logs |
| `skills/<product>/SKILL.md` | An agent skill that tells an agent how to install and use the product |
| `llms.txt` | A short map of the docs for language models |
| `glama.json` | Only for a product with an MCP server: the server listing data |
| `runs/` | The benchmark run files that the README numbers link to |

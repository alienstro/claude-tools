#!/usr/bin/env bash
# Self-test of the benchmark check of release-check.sh. Usage: release-check.test.sh
set -euo pipefail
check=$(cd "$(dirname "$0")" && pwd)/release-check.sh
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
# An empty HOME keeps the global git config (signing, hooks) out of the test commits.
export HOME="$tmp" GIT_CONFIG_NOSYSTEM=1
cd "$tmp"; git init -q; git config user.email t@example.invalid; git config user.name t
commit() { git add -A; git commit -qm "$1"; git branch -f ship/t >/dev/null; }
runs_missing() {
  local out; out=$("$check" t p 2>&1) || true
  if grep -q '^ERROR' <<<"$out"; then echo "FAIL: release-check.sh did not run: $out"; exit 1; fi
  grep -q "^MISSING: runs/" <<<"$out"
}

echo '# P' > README.md; commit plain
runs_missing && { echo "FAIL: runs/ is required without a Measured benchmarks section"; exit 1; }
printf '## Measured Benchmarks\n' >> README.md; commit bench
runs_missing || { echo "FAIL: no MISSING line for runs/"; exit 1; }
printf '| stop | n=50 | [10.7 ms](runs/2026-12-17/stop.json). |\n' >> README.md; commit link
runs_missing || { echo "FAIL: a link to a missing run file passes"; exit 1; }
mkdir -p runs/2026-12-17; echo '{}' > runs/2026-12-17/stop.json; commit run
runs_missing && { echo "FAIL: the linked run file exists, but the check still fails"; exit 1; }
echo "release-check.test: PASS"

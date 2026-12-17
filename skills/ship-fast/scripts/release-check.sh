#!/usr/bin/env bash
# Fail-closed gate before a release or a push: every required step of ship-fast left its file
# on the committed branch. Usage: release-check.sh <run> <product> [branch]
set -uo pipefail
run=${1:?run name} product=${2:?product name, as in assets/<product>-...} ref=${3:-ship/$1}
repo=$(git rev-parse --show-toplevel) || exit 2
c=$(git -C "$repo" rev-parse --verify -q "$ref^{commit}") || { echo "ERROR: no branch $ref" >&2; exit 2; }
fail=0; miss() { echo "MISSING: $1"; fail=1; }
has() { git -C "$repo" cat-file -e "$c:$1" 2>/dev/null || miss "$1"; }
first() { git -C "$repo" cat-file blob "$c:$1" 2>/dev/null | head -1; }
gate() {   # <file> <exact first line>
  local l; l=$(first "$1")
  if [ -z "$l" ]; then miss "$1 (a required step did not run)"; elif [ "$l" != "$2" ]; then miss "$1 says '$l', not '$2'"; fi
}
# The design gate passed for the committed design.
a="$HOME/.ship-fast/$(basename "$repo")/$run/DESIGN-APPROVED"
[ -f "$a" ] && [ "$(head -1 "$a")" = "$(git -C "$repo" rev-parse -q --verify "$c:design")" ] ||
  miss "a design reviewer PASS for the committed design/ (run spawn-worker.sh review-design $run)"
# The feature gate passed for this exact tree. Any later change needs a new verify run.
v="$HOME/.ship-fast/$(basename "$repo")/$run/VERIFIED"
[ -f "$v" ] && [ "$(head -1 "$v")" = "$(git -C "$repo" rev-parse "$c^{tree}")" ] ||
  miss "a verify PASS for this exact tree (run ship-verify: spawn-worker.sh verify-list $run, then verify $run)"
for f in PRODUCT.md DESIGN.md README.md Makefile CONTRIBUTING.md SECURITY.md .env.example; do has "$f"; done
git -C "$repo" ls-tree --name-only "$c:.github/workflows" 2>/dev/null | grep -q . || miss ".github/workflows/ (CI)"
# Each README benchmark number links to a committed run file (references/live-proof.md).
# A here-string, not a pipe: grep -q in a pipe can end with SIGPIPE, and pipefail then skips the check.
readme=$(git -C "$repo" cat-file blob "$c:README.md" 2>/dev/null)
if grep -qi 'measured benchmarks' <<<"$readme"; then
  links=$(grep -oE 'runs/[^])[:space:]"#]+' <<<"$readme" | sed 's/[.,;:]*$//' | sort -u)
  [ -n "$links" ] || miss "runs/ (a run file link for the Measured benchmarks of the README)"
  for f in $links; do has "$f"; done
fi
# The UX reviews of the whole app, with each Critical and High finding fixed.
gate reviews/evaluate.md 'OPEN CRITICAL/HIGH: 0'
gate reviews/critique.md 'OPEN CRITICAL/HIGH: 0'
gate reviews/visual-check.md 'VISUAL CHECK: PASS'
# The launch kit, named as section 4 of references/freefall-release-kit.md says.
for k in logo-dark logo-light readme-hero-dark readme-hero-light feature-how-it-works feature-compare; do has "assets/$product-$k.png"; done
[ "$(git -C "$repo" ls-tree --name-only "$c:assets" 2>/dev/null | grep -c "^$product-app-.*\.png$")" -ge 2 ] || miss "2 or more assets/$product-app-*.png"
gif=$(git -C "$repo" ls-tree -l "$c:assets" 2>/dev/null | awk -v p="$product-hook-" '$5 ~ "^"p && $5 ~ /\.gif$/ {print $4; exit}')
[ -n "$gif" ] && [ "$gif" -lt 1048576 ] || miss "assets/$product-hook-*.gif under 1 MB"
git -C "$repo" ls-tree --name-only "$c:assets" 2>/dev/null | grep -qE "^$product-.*\.(mp4|webm)$" || miss "the launch video assets/$product-*.mp4"
# The video and the assets must come from the current design: none may be older than design/.
dt=$(git -C "$repo" log -1 --format=%ct "$c" -- design); vt=$(git -C "$repo" log -1 --format=%ct "$c" -- 'assets/*.mp4' 'assets/*.webm')
[ -z "$dt" ] || [ -z "$vt" ] || [ "$vt" -ge "$dt" ] || miss "a launch video made after the last change to design/"
if [ "$fail" = 0 ]; then echo "RELEASE CHECK: PASS ($ref $(git -C "$repo" rev-parse --short "$c"))"; else echo "RELEASE CHECK: FAIL"; exit 1; fi

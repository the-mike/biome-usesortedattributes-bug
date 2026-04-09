#!/usr/bin/env bash
# Reproduce the @biomejs/biome 2.4.10 useSortedAttributes JSX duplication bug.
#
# Usage:  ./reproduce.sh
#
# Exit codes:
#   0  bug reproduced (noDuplicateJsxProps detected on the post-fix file)
#   1  bug did NOT reproduce (Biome may have fixed it — investigate!)
#   2  setup error (dependencies missing, etc.)
#
# Note: we do NOT use "did the file grow" as a signal — on tiny inputs the
# formatter can collapse the duplicated element onto a single line so the
# file actually shrinks. The reliable signal is the noDuplicateJsxProps
# diagnostic on the post-fix output.

set -uo pipefail

cd "$(dirname "$0")"

INPUT="src/Repro.pristine.tsx"
TARGET="src/Repro.tsx"

cyan() { printf '\033[36m%s\033[0m\n' "$*"; }
green() { printf '\033[32m%s\033[0m\n' "$*"; }
red() { printf '\033[31m%s\033[0m\n' "$*"; }
dim() { printf '\033[2m%s\033[0m\n' "$*"; }

if [ ! -d node_modules ]; then
  cyan "==> Installing dependencies (one-time)…"
  bun install || { red "bun install failed"; exit 2; }
fi

biome_version=$(bun x biome --version 2>/dev/null | awk '{print $NF}')
cyan "==> Biome version: ${biome_version}"

cyan "==> Restoring pristine input from ${INPUT}"
cp "${INPUT}" "${TARGET}"

before_lines=$(wc -l < "${TARGET}" | tr -d ' ')
cyan "==> Input  : ${before_lines} lines"

cyan "==> Running: bun x ultracite fix ${TARGET}"
dim "    (equivalent: bun x biome check --write ${TARGET})"
bun x ultracite fix "${TARGET}" >/dev/null 2>&1 || true

after_lines=$(wc -l < "${TARGET}" | tr -d ' ')
cyan "==> Output : ${after_lines} lines"

cyan "==> Re-checking the auto-fixed file with Biome…"
check_output=$(bun x biome check "${TARGET}" 2>&1 || true)

dup_detected=0
if echo "${check_output}" | grep -q 'noDuplicateJsxProps'; then
  dup_detected=1
fi

echo
if [ "${dup_detected}" = 1 ]; then
  green "✓ BUG REPRODUCED"
  echo
  echo "  - Lines: ${before_lines} → ${after_lines}"
  echo "  - Biome's own linter now flags lint/suspicious/noDuplicateJsxProps on the auto-fix output"
  echo
  echo "  Diff (pristine → mangled):"
  diff -u "${INPUT}" "${TARGET}" | sed 's/^/    /'
  echo
  cyan "==> Restoring pristine state for next run"
  cp "${INPUT}" "${TARGET}"
  exit 0
else
  red "✗ BUG DID NOT REPRODUCE"
  echo
  echo "  - Lines: ${before_lines} → ${after_lines}"
  echo "  - noDuplicateJsxProps detected: ${dup_detected}"
  echo
  echo "  This may mean Biome ${biome_version} has fixed the bug. Inspect the output:"
  echo "${check_output}" | sed 's/^/    /'
  exit 1
fi

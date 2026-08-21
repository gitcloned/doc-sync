#!/usr/bin/env bash
# run_ai_smoke.sh — AI output smoke tests (run manually, not in CI)
#
# Sets up the fixture repo, runs /doc-sync full against it,
# then checks that the output doc contains required sections.
#
# Prerequisites: AI harness (claude / codex / etc.) must be installed and logged in.

set -euo pipefail

SKILL_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FIXTURE="$SKILL_ROOT/tests/fixtures/sample-repo"
EXPECTED="$SKILL_ROOT/tests/fixtures/expected-sections.txt"
OUTPUT_DIR="/tmp/doc-sync-test-output"
OUTPUT_DOC="$OUTPUT_DIR/sample-repo.md"

echo "=== doc-sync AI smoke test ==="
echo ""

# 1. Set up fixture repo
REPO_DIR="$(mktemp -d)"
echo "Setting up fixture repo at $REPO_DIR..."
bash "$FIXTURE/setup.sh" "$REPO_DIR" > /dev/null
cp "$FIXTURE/document.md" "$REPO_DIR/document.md"

# 2. Create output dir
mkdir -p "$OUTPUT_DIR"

# 3. Run doc-sync full
echo "Running /doc-sync full..."
cd "$REPO_DIR"
# TODO: invoke AI non-interactively here
# bash "$SKILL_ROOT/scripts/invoke-ai.sh" "/doc-sync full"
echo "  (invoke-ai.sh not yet implemented — skipping AI step)"

# 4. Check output exists
echo ""
echo "--- Checking output ---"
PASS=0
FAIL=0

if [ ! -f "$OUTPUT_DOC" ]; then
  echo "FAIL: output doc not created at $OUTPUT_DOC"
  FAIL=$((FAIL + 1))
else
  echo "PASS: output doc exists"
  PASS=$((PASS + 1))

  # 5. Check required sections
  while IFS= read -r section; do
    # Skip comments and blank lines
    [[ "$section" =~ ^#.*$ || -z "$section" ]] && continue

    if grep -qi "$section" "$OUTPUT_DOC"; then
      echo "PASS: section found — '$section'"
      PASS=$((PASS + 1))
    else
      echo "FAIL: section missing — '$section'"
      FAIL=$((FAIL + 1))
    fi
  done < "$EXPECTED"

  # 6. Check doc is not empty
  WORD_COUNT=$(wc -w < "$OUTPUT_DOC")
  if [ "$WORD_COUNT" -gt 50 ]; then
    echo "PASS: doc has content ($WORD_COUNT words)"
    PASS=$((PASS + 1))
  else
    echo "FAIL: doc seems too short ($WORD_COUNT words)"
    FAIL=$((FAIL + 1))
  fi

  # 7. Check no placeholder text
  if grep -qi "TODO\|\.\.\.\|placeholder" "$OUTPUT_DOC"; then
    echo "FAIL: doc contains placeholder text"
    FAIL=$((FAIL + 1))
  else
    echo "PASS: no placeholder text found"
    PASS=$((PASS + 1))
  fi
fi

# Cleanup
rm -rf "$REPO_DIR"

echo ""
echo "=== Results: $PASS passed, $FAIL failed ==="
[ "$FAIL" -eq 0 ] && exit 0 || exit 1

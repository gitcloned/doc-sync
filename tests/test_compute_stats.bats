#!/usr/bin/env bats
# Tests for scripts/compute-stats.sh

setup() {
  DOCS_FOLDER="$(mktemp -d)"
  SKILL_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  SCRIPT="$SKILL_ROOT/scripts/compute-stats.sh"
}

teardown() {
  rm -rf "$DOCS_FOLDER"
}

# ── Argument validation ───────────────────────────────────────────────────────

@test "exits 1 when no args given" {
  run bash "$SCRIPT"
  [ "$status" -ne 0 ]
}

@test "exits 1 when docs_folder does not exist" {
  run bash "$SCRIPT" "/nonexistent/path/$$"
  [ "$status" -ne 0 ]
}

# ── Output format ─────────────────────────────────────────────────────────────

@test "first line is SNAPSHOT_DATE=YYYY-MM-DD" {
  run bash "$SCRIPT" "$DOCS_FOLDER"
  [ "$status" -eq 0 ]
  echo "$output" | head -1 | grep -q "^SNAPSHOT_DATE=[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}$"
}

@test "exits 0 with empty docs_folder" {
  run bash "$SCRIPT" "$DOCS_FOLDER"
  [ "$status" -eq 0 ]
}

# ── Stub detection ────────────────────────────────────────────────────────────

@test "marks stub files as stub" {
  printf "# Title\n\nNot yet documented. Run doc-sync full to generate.\n" > "$DOCS_FOLDER/system.md"
  run bash "$SCRIPT" "$DOCS_FOLDER"
  echo "$output" | grep -q "^stub|system.md|"
}

@test "marks real content files as new when no snapshot" {
  printf "# Real\n\nSome real content here.\n" > "$DOCS_FOLDER/system.md"
  run bash "$SCRIPT" "$DOCS_FOLDER"
  echo "$output" | grep -q "^new|system.md|"
}

# ── Change detection ──────────────────────────────────────────────────────────

@test "marks unchanged when line count matches snapshot" {
  printf "# Title\n\nContent line.\n" > "$DOCS_FOLDER/system.md"
  lines="$(wc -l < "$DOCS_FOLDER/system.md" | tr -d ' ')"

  DOC_MD="$(mktemp)"
  printf "### Structure\n\n| File | Lines | Last modified | Since last sync |\n|---|---|---|---|\n| system.md | $lines | 2026-08-01 | — |\n\n### Semantic Map\n" > "$DOC_MD"

  run bash "$SCRIPT" "$DOCS_FOLDER" "$DOC_MD"
  echo "$output" | grep -q "^unchanged|system.md|"
  rm -f "$DOC_MD"
}

@test "marks changed when line count differs from snapshot" {
  printf "# Title\n\nContent line.\nAnother line.\nYet another.\n" > "$DOCS_FOLDER/system.md"

  DOC_MD="$(mktemp)"
  printf "### Structure\n\n| File | Lines | Last modified | Since last sync |\n|---|---|---|---|\n| system.md | 1 | 2026-08-01 | — |\n\n### Semantic Map\n" > "$DOC_MD"

  run bash "$SCRIPT" "$DOCS_FOLDER" "$DOC_MD"
  echo "$output" | grep -q "^changed|system.md|"
  rm -f "$DOC_MD"
}

# ── Deletion detection ────────────────────────────────────────────────────────

@test "marks deleted when file was in snapshot but not on disk" {
  # Snapshot references old.md but we don't create it on disk
  DOC_MD="$(mktemp)"
  printf "### Structure\n\n| File | Lines | Last modified | Since last sync |\n|---|---|---|---|\n| old.md | 10 | 2026-08-01 | — |\n\n### Semantic Map\n" > "$DOC_MD"

  run bash "$SCRIPT" "$DOCS_FOLDER" "$DOC_MD"
  echo "$output" | grep -q "^deleted|old.md|"
  rm -f "$DOC_MD"
}

# ── Directory detection ───────────────────────────────────────────────────────

@test "detects new subdirectories" {
  mkdir -p "$DOCS_FOLDER/features"
  run bash "$SCRIPT" "$DOCS_FOLDER"
  echo "$output" | grep -q "^new|features/|"
}

@test "marks known subdirectory as unchanged" {
  mkdir -p "$DOCS_FOLDER/features"
  DOC_MD="$(mktemp)"
  printf "### Structure\n\n| File | Lines | Last modified | Since last sync |\n|---|---|---|---|\n| features/ | dir | 2026-08-01 | — |\n\n### Semantic Map\n" > "$DOC_MD"

  run bash "$SCRIPT" "$DOCS_FOLDER" "$DOC_MD"
  echo "$output" | grep -q "^unchanged|features/|"
  rm -f "$DOC_MD"
}

# ── Multiple files ────────────────────────────────────────────────────────────

@test "handles multiple files correctly" {
  printf "# Real content\nLine 2\n" > "$DOCS_FOLDER/system.md"
  printf "# Real content\nLine 2\n" > "$DOCS_FOLDER/data.md"
  printf "Not yet documented.\n" > "$DOCS_FOLDER/api.md"

  run bash "$SCRIPT" "$DOCS_FOLDER"
  echo "$output" | grep -q "^new|system.md|"
  echo "$output" | grep -q "^new|data.md|"
  echo "$output" | grep -q "^stub|api.md|"
}

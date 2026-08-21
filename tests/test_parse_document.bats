#!/usr/bin/env bats
# Tests for document.md parsing logic
# Parsing will live in scripts/parse-document.sh once implemented

setup() {
  SKILL_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  FIXTURES="$SKILL_ROOT/tests/fixtures"
}

@test "reads docs_folder from minimal config" {
  skip "parse-document.sh not yet implemented"
  result=$(bash "$SKILL_ROOT/scripts/parse-document.sh" docs_folder "$FIXTURES/document-minimal.md")
  [ "$result" = "/tmp/test-docs" ]
}

@test "reads sync_branches as space-separated list" {
  skip "parse-document.sh not yet implemented"
  result=$(bash "$SKILL_ROOT/scripts/parse-document.sh" sync_branches "$FIXTURES/document-full.md")
  [ "$result" = "main develop" ]
}

@test "returns empty string for missing optional docs_repo" {
  skip "parse-document.sh not yet implemented"
  result=$(bash "$SKILL_ROOT/scripts/parse-document.sh" docs_repo "$FIXTURES/document-minimal.md")
  [ -z "$result" ]
}

@test "reads docs_repo when present" {
  skip "parse-document.sh not yet implemented"
  result=$(bash "$SKILL_ROOT/scripts/parse-document.sh" docs_repo "$FIXTURES/document-full.md")
  [ "$result" = "git@github.com:org/docs.git" ]
}

@test "extracts Documentation Rules section as text" {
  skip "parse-document.sh not yet implemented"
  result=$(bash "$SKILL_ROOT/scripts/parse-document.sh" rules "$FIXTURES/document-full.md")
  echo "$result" | grep -q "architectural decisions"
}

@test "handles sync_branches: all correctly" {
  skip "parse-document.sh not yet implemented"
  result=$(bash "$SKILL_ROOT/scripts/parse-document.sh" sync_branches "$FIXTURES/document-all-branches.md")
  [ "$result" = "all" ]
}

@test "exits non-zero if document.md is missing" {
  skip "parse-document.sh not yet implemented"
  run bash "$SKILL_ROOT/scripts/parse-document.sh" docs_folder "/nonexistent/document.md"
  [ "$status" -ne 0 ]
}

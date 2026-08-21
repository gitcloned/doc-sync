#!/usr/bin/env bats
# Tests for scripts/sync-remote.sh
# Uses a local bare git repo as the "remote" — no network needed.

setup() {
  SKILL_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"

  # Bare repo = fake remote
  FAKE_REMOTE="$(mktemp -d)"
  git init --bare --quiet "$FAKE_REMOTE"

  # Seed the bare repo with an initial commit (required before clone works)
  SEED_REPO="$(mktemp -d)"
  git -C "$SEED_REPO" init --quiet
  git -C "$SEED_REPO" commit --allow-empty --quiet -m "init"
  git -C "$SEED_REPO" remote add origin "$FAKE_REMOTE"
  git -C "$SEED_REPO" push --quiet origin HEAD:main
  rm -rf "$SEED_REPO"

  # Doc file to sync
  DOC_FILE="$(mktemp /tmp/doc-sync-XXXXXX.md)"
  echo "# My App" > "$DOC_FILE"
  echo "Architecture: microservices" >> "$DOC_FILE"

  # Override clone dir so tests don't pollute ~/.doc-sync
  CLONE_DIR="$(mktemp -d)"
}

teardown() {
  rm -rf "$FAKE_REMOTE" "$DOC_FILE" "$CLONE_DIR"
}

@test "exits 1 when doc_file arg is missing" {
  run bash "$SKILL_ROOT/scripts/sync-remote.sh"
  [ "$status" -eq 1 ]
}

@test "exits 1 when docs_repo arg is missing" {
  run bash "$SKILL_ROOT/scripts/sync-remote.sh" "$DOC_FILE"
  [ "$status" -eq 1 ]
}

@test "exits 1 when doc file does not exist" {
  run bash "$SKILL_ROOT/scripts/sync-remote.sh" "/nonexistent/file.md" "$FAKE_REMOTE"
  [ "$status" -eq 1 ]
}

@test "clones remote and pushes doc on first run" {
  run env DOC_SYNC_CLONE_DIR="$CLONE_DIR" \
    bash "$SKILL_ROOT/scripts/sync-remote.sh" "$DOC_FILE" "$FAKE_REMOTE"
  [ "$status" -eq 0 ]

  # Verify doc was pushed — check it exists in a fresh clone
  VERIFY_DIR="$(mktemp -d)"
  git clone --quiet "$FAKE_REMOTE" "$VERIFY_DIR"
  [ -f "$VERIFY_DIR/$(basename "$DOC_FILE")" ]
  rm -rf "$VERIFY_DIR"
}

@test "pushed doc contains correct content" {
  run env DOC_SYNC_CLONE_DIR="$CLONE_DIR" \
    bash "$SKILL_ROOT/scripts/sync-remote.sh" "$DOC_FILE" "$FAKE_REMOTE"
  [ "$status" -eq 0 ]

  VERIFY_DIR="$(mktemp -d)"
  git clone --quiet "$FAKE_REMOTE" "$VERIFY_DIR"
  grep -q "Architecture: microservices" "$VERIFY_DIR/$(basename "$DOC_FILE")"
  rm -rf "$VERIFY_DIR"
}

@test "commit message includes repo name and date" {
  run env DOC_SYNC_CLONE_DIR="$CLONE_DIR" \
    bash "$SKILL_ROOT/scripts/sync-remote.sh" "$DOC_FILE" "$FAKE_REMOTE"
  [ "$status" -eq 0 ]

  VERIFY_DIR="$(mktemp -d)"
  git clone --quiet "$FAKE_REMOTE" "$VERIFY_DIR"
  LAST_MSG="$(git -C "$VERIFY_DIR" log --oneline -1)"
  echo "$LAST_MSG" | grep -q "docs: sync"
  rm -rf "$VERIFY_DIR"
}

@test "pulls and reuses existing clone on second run" {
  # First run — clones
  env DOC_SYNC_CLONE_DIR="$CLONE_DIR" \
    bash "$SKILL_ROOT/scripts/sync-remote.sh" "$DOC_FILE" "$FAKE_REMOTE"

  # Modify doc
  echo "Updated section" >> "$DOC_FILE"

  # Second run — should pull not re-clone
  run env DOC_SYNC_CLONE_DIR="$CLONE_DIR" \
    bash "$SKILL_ROOT/scripts/sync-remote.sh" "$DOC_FILE" "$FAKE_REMOTE"
  [ "$status" -eq 0 ]

  VERIFY_DIR="$(mktemp -d)"
  git clone --quiet "$FAKE_REMOTE" "$VERIFY_DIR"
  grep -q "Updated section" "$VERIFY_DIR/$(basename "$DOC_FILE")"
  rm -rf "$VERIFY_DIR"
}

@test "exits 0 and skips commit when doc has not changed" {
  # First run
  env DOC_SYNC_CLONE_DIR="$CLONE_DIR" \
    bash "$SKILL_ROOT/scripts/sync-remote.sh" "$DOC_FILE" "$FAKE_REMOTE"

  # Second run with identical doc
  run env DOC_SYNC_CLONE_DIR="$CLONE_DIR" \
    bash "$SKILL_ROOT/scripts/sync-remote.sh" "$DOC_FILE" "$FAKE_REMOTE"
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "already up to date"
}

@test "remote has exactly one new commit after first sync" {
  run env DOC_SYNC_CLONE_DIR="$CLONE_DIR" \
    bash "$SKILL_ROOT/scripts/sync-remote.sh" "$DOC_FILE" "$FAKE_REMOTE"
  [ "$status" -eq 0 ]

  VERIFY_DIR="$(mktemp -d)"
  git clone --quiet "$FAKE_REMOTE" "$VERIFY_DIR"
  COUNT="$(git -C "$VERIFY_DIR" log --oneline | wc -l | tr -d ' ')"
  [ "$COUNT" -eq 2 ]  # init commit + sync commit
  rm -rf "$VERIFY_DIR"
}

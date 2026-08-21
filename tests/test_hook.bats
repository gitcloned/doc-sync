#!/usr/bin/env bats
# Tests for scripts/post-push.sh branch filtering logic

setup() {
  TEST_REPO="$(mktemp -d)"
  git -C "$TEST_REPO" init -q
  git -C "$TEST_REPO" commit --allow-empty -m "initial" -q
  SKILL_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"

  cat > "$TEST_REPO/document.md" << EOF
# Document Config

docs_folder: /tmp/test-docs
sync_branches: [main]
EOF
}

teardown() {
  rm -rf "$TEST_REPO"
}

@test "hook always exits 0 even when AI invocation would fail" {
  cd "$TEST_REPO"
  run bash -c "echo 'refs/heads/main abc123 refs/heads/main def456' | \
    DOC_SYNC_SKILL_DIR='$SKILL_ROOT' bash '$SKILL_ROOT/scripts/post-push.sh'"
  [ "$status" -eq 0 ]
}

@test "hook triggers sync on configured branch (main)" {
  STUB="$(mktemp)" && rm "$STUB"
  cd "$TEST_REPO"
  run bash -c "echo 'refs/heads/main abc123 refs/heads/main def456' | \
    INVOKE_AI_STUB='$STUB' bash '$SKILL_ROOT/scripts/post-push.sh'"
  [ "$status" -eq 0 ]
  [ -f "$STUB" ]
}

@test "hook does NOT trigger sync on non-configured branch (feature/x)" {
  STUB="$(mktemp)" && rm "$STUB"
  cd "$TEST_REPO"
  run bash -c "echo 'refs/heads/feature/x abc123 refs/heads/feature/x def456' | \
    INVOKE_AI_STUB='$STUB' bash '$SKILL_ROOT/scripts/post-push.sh'"
  [ "$status" -eq 0 ]
  ! [ -f "$STUB" ]
}

@test "hook does NOT trigger on develop when only main is configured" {
  STUB="$(mktemp)" && rm "$STUB"
  cd "$TEST_REPO"
  run bash -c "echo 'refs/heads/develop abc123 refs/heads/develop def456' | \
    INVOKE_AI_STUB='$STUB' bash '$SKILL_ROOT/scripts/post-push.sh'"
  [ "$status" -eq 0 ]
  ! [ -f "$STUB" ]
}

@test "hook triggers on all branches when sync_branches is 'all'" {
  sed -i '' 's/sync_branches: \[main\]/sync_branches: all/' "$TEST_REPO/document.md"
  STUB="$(mktemp)" && rm "$STUB"
  cd "$TEST_REPO"
  run bash -c "echo 'refs/heads/feature/x abc123 refs/heads/feature/x def456' | \
    INVOKE_AI_STUB='$STUB' bash '$SKILL_ROOT/scripts/post-push.sh'"
  [ "$status" -eq 0 ]
  [ -f "$STUB" ]
}

@test "hook triggers on second configured branch (develop)" {
  sed -i '' 's/sync_branches: \[main\]/sync_branches: [main, develop]/' "$TEST_REPO/document.md"
  STUB="$(mktemp)" && rm "$STUB"
  cd "$TEST_REPO"
  run bash -c "echo 'refs/heads/develop abc123 refs/heads/develop def456' | \
    INVOKE_AI_STUB='$STUB' bash '$SKILL_ROOT/scripts/post-push.sh'"
  [ "$status" -eq 0 ]
  [ -f "$STUB" ]
}

@test "hook is silent and exits 0 when document.md is missing" {
  rm "$TEST_REPO/document.md"
  cd "$TEST_REPO"
  run bash -c "echo 'refs/heads/main abc123 refs/heads/main def456' | \
    bash '$SKILL_ROOT/scripts/post-push.sh'"
  [ "$status" -eq 0 ]
}

@test "hook is silent and exits 0 when sync_branches missing from document.md" {
  printf '# Document Config\ndocs_folder: /tmp/test-docs\n' > "$TEST_REPO/document.md"
  STUB="$(mktemp)" && rm "$STUB"
  cd "$TEST_REPO"
  run bash -c "echo 'refs/heads/main abc123 refs/heads/main def456' | \
    INVOKE_AI_STUB='$STUB' bash '$SKILL_ROOT/scripts/post-push.sh'"
  [ "$status" -eq 0 ]
  ! [ -f "$STUB" ]
}

@test "hook handles branch names with slashes (feature/my-feature)" {
  sed -i '' 's|sync_branches: \[main\]|sync_branches: [feature/my-feature]|' "$TEST_REPO/document.md"
  STUB="$(mktemp)" && rm "$STUB"
  cd "$TEST_REPO"
  run bash -c "echo 'refs/heads/feature/my-feature abc123 refs/heads/feature/my-feature def456' | \
    INVOKE_AI_STUB='$STUB' bash '$SKILL_ROOT/scripts/post-push.sh'"
  [ "$status" -eq 0 ]
  [ -f "$STUB" ]
}

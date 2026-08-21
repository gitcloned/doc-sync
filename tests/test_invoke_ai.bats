#!/usr/bin/env bats
# Tests for scripts/invoke-ai.sh

setup() {
  SKILL_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  # Temp dir for stub binaries
  STUB_BIN="$(mktemp -d)"
}

teardown() {
  rm -rf "$STUB_BIN"
}

make_stub() {
  local name="$1"
  local exit_code="${2:-0}"
  local output="${3:-stub $name called}"
  cat > "$STUB_BIN/$name" << EOF
#!/usr/bin/env bash
echo "$output"
exit $exit_code
EOF
  chmod +x "$STUB_BIN/$name"
}

@test "exits 1 when no harness is found" {
  run env PATH="/usr/bin:/bin" bash "$SKILL_ROOT/scripts/invoke-ai.sh" "/doc-sync"
  [ "$status" -eq 1 ]
  echo "$output" | grep -q "No supported AI harness found"
}

@test "detects claude first when available" {
  make_stub "claude" 0 "claude stub ok"
  run env PATH="$STUB_BIN:/usr/bin:/bin" bash "$SKILL_ROOT/scripts/invoke-ai.sh" "/doc-sync"
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "Using harness: claude"
}

@test "falls back to codex when claude is absent" {
  make_stub "codex" 0 "codex stub ok"
  run env PATH="$STUB_BIN:/usr/bin:/bin" bash "$SKILL_ROOT/scripts/invoke-ai.sh" "/doc-sync"
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "Using harness: codex"
}

@test "falls back to gemini when claude and codex are absent" {
  make_stub "gemini" 0 "gemini stub ok"
  run env PATH="$STUB_BIN:/usr/bin:/bin" bash "$SKILL_ROOT/scripts/invoke-ai.sh" "/doc-sync"
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "Using harness: gemini"
}

@test "exits 1 when harness invocation fails" {
  make_stub "claude" 1 "claude stub failed"
  run env PATH="$STUB_BIN:/usr/bin:/bin" bash "$SKILL_ROOT/scripts/invoke-ai.sh" "/doc-sync"
  [ "$status" -eq 1 ]
}

@test "passes custom command to harness" {
  # Stub that records its args
  cat > "$STUB_BIN/claude" << 'EOF'
#!/usr/bin/env bash
echo "ARGS: $*"
exit 0
EOF
  chmod +x "$STUB_BIN/claude"
  run env PATH="$STUB_BIN:/usr/bin:/bin" bash "$SKILL_ROOT/scripts/invoke-ai.sh" "/doc-sync full"
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "/doc-sync full"
}

@test "defaults to /doc-sync when no command given" {
  cat > "$STUB_BIN/claude" << 'EOF'
#!/usr/bin/env bash
echo "ARGS: $*"
exit 0
EOF
  chmod +x "$STUB_BIN/claude"
  run env PATH="$STUB_BIN:/usr/bin:/bin" bash "$SKILL_ROOT/scripts/invoke-ai.sh"
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "/doc-sync"
}

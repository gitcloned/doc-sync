#!/usr/bin/env bash
# invoke-ai.sh — harness-agnostic wrapper to run the doc-sync skill non-interactively
#
# Usage: invoke-ai.sh [command]
#   command — skill command to run (default: /doc-sync)
#
# Detects which AI harness is installed and invokes it headlessly.
# Exits 0 on success, 1 if no harness found or invocation fails.
#
# Harness flags (verified):
#   claude  — claude -p "<cmd>"        (Claude Code, -p = non-interactive print mode)
#   codex   — codex exec "<cmd>"       (OpenAI Codex CLI, exec = headless subcommand)
#   gemini  — gemini -p "<cmd>"        (Gemini CLI, -p = non-interactive prompt flag)
#
# To add a harness: add a detect_<name> and invoke_<name> function,
# then add the name to HARNESS_PRIORITY.

set -uo pipefail

COMMAND="${1:-/doc-sync}"
LOG_PREFIX="doc-sync[invoke-ai]"

# Tools the skill needs. Format is harness-specific — see invoke_* functions.
CLAUDE_ALLOWED_TOOLS="Read,Write,Bash"

# Detection order — first found wins.
HARNESS_PRIORITY=(claude codex gemini)

# ── Harness detection ─────────────────────────────────────────────────────────

detect_claude() { command -v claude > /dev/null 2>&1; }
detect_codex()  { command -v codex  > /dev/null 2>&1; }
detect_gemini() { command -v gemini > /dev/null 2>&1; }

# ── Harness invocation ────────────────────────────────────────────────────────

invoke_claude() {
  local cmd="$1"
  # -p: non-interactive print mode (reads prompt, runs, prints, exits)
  # --allowedTools: pre-approve tools so no permission prompts block the hook
  claude -p "$cmd" --allowedTools "$CLAUDE_ALLOWED_TOOLS"
}

invoke_codex() {
  local cmd="$1"
  # exec: headless subcommand (prompt in, result out, exits cleanly)
  # --full-auto: suppresses interactive approval prompts
  codex exec --full-auto "$cmd"
}

invoke_gemini() {
  local cmd="$1"
  # -p / --prompt: non-interactive mode (single prompt, exits)
  gemini -p "$cmd"
}

# ── Main ──────────────────────────────────────────────────────────────────────

log() { echo "$LOG_PREFIX: $*" >&2; }

# Detect harness
DETECTED_HARNESS=""
for harness in "${HARNESS_PRIORITY[@]}"; do
  if "detect_$harness"; then
    DETECTED_HARNESS="$harness"
    break
  fi
done

if [[ -z "$DETECTED_HARNESS" ]]; then
  log "No supported AI harness found. Tried: ${HARNESS_PRIORITY[*]}"
  log "Install one of: claude (Claude Code), codex (OpenAI Codex CLI), gemini (Gemini CLI)"
  exit 1
fi

log "Using harness: $DETECTED_HARNESS"
log "Running: $COMMAND"

# Invoke
if "invoke_$DETECTED_HARNESS" "$COMMAND"; then
  log "Done."
  exit 0
else
  EXIT_CODE=$?
  log "Harness exited with code $EXIT_CODE."
  exit 1
fi

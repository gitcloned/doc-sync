#!/usr/bin/env bash
# install-global.sh — installs the doc-sync skill for all detected AI harnesses
#
# Usage: bash install-global.sh [--dry-run]
#
# Copies the skill folder to each harness's skills directory so /doc-sync
# becomes available as a slash command in any session.
#
# Supported harnesses and their skill locations:
#   Claude Code  → ~/.claude/skills/doc-sync/
#   Codex CLI    → ~/.codex/skills/doc-sync/
#   Gemini CLI   → ~/.gemini/skills/doc-sync/

set -euo pipefail

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_NAME="doc-sync"
DRY_RUN=0
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=1

log()     { echo "  $*"; }
success() { echo "✓ $*"; }
skip()    { echo "– $*"; }
drylog()  { echo "  [dry-run] $*"; }

echo ""
echo "doc-sync global install"
echo "  Source: $SKILL_DIR"
echo ""

# ── Harness definitions ───────────────────────────────────────────────────────
# Format: "binary|skills_dir"
HARNESSES=(
  "claude|$HOME/.claude/skills"
  "codex|$HOME/.codex/skills"
  "gemini|$HOME/.gemini/skills"
)

INSTALLED=0
SKIPPED=0

for entry in "${HARNESSES[@]}"; do
  BINARY="${entry%%|*}"
  SKILLS_DIR="${entry##*|}"
  TARGET="$SKILLS_DIR/$SKILL_NAME"

  if ! command -v "$BINARY" > /dev/null 2>&1; then
    skip "$BINARY not found — skipping"
    SKIPPED=$((SKIPPED + 1))
    continue
  fi

  echo "Found: $BINARY"

  if [[ "$DRY_RUN" -eq 1 ]]; then
    drylog "would copy skill to $TARGET"
    INSTALLED=$((INSTALLED + 1))
    continue
  fi

  mkdir -p "$SKILLS_DIR"

  # Remove old version if present
  [[ -d "$TARGET" ]] && rm -rf "$TARGET"

  # Copy skill folder (exclude tests, git, dev files)
  rsync -a --exclude='.git' --exclude='tests/' --exclude='*.bats' \
    "$SKILL_DIR/" "$TARGET/"

  success "Installed for $BINARY → $TARGET"
  INSTALLED=$((INSTALLED + 1))
done

echo ""

if [[ "$INSTALLED" -eq 0 ]]; then
  echo "No supported AI harness found. Install one of:"
  echo "  Claude Code : https://claude.ai/code"
  echo "  OpenAI Codex: https://github.com/openai/codex"
  echo "  Gemini CLI  : https://github.com/google-gemini/gemini-cli"
  exit 1
fi

if [[ "$DRY_RUN" -eq 0 ]]; then
  echo "Installed for $INSTALLED harness(es). $SKIPPED skipped (not installed)."
  echo ""
  echo "Next: open a repo and run /doc-sync install"
fi

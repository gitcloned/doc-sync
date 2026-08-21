#!/usr/bin/env bash
# post-push.sh — git hook that fires doc-sync on push to configured branches
#
# Git calls this hook after a successful push, passing pushed refs on stdin:
#   <local-ref> <local-sha> <remote-ref> <remote-sha>
#
# This script is the canonical source; install.sh embeds its content into
# .git/hooks/post-push with DOC_SYNC_SKILL_DIR baked in as an absolute path.
# When run directly (e.g. in tests), SKILL_DIR is derived from script location.
#
# IMPORTANT: this script must ALWAYS exit 0. A failing hook must never block a push.

# Do not use set -e here — we handle all errors manually to guarantee exit 0.
set -uo pipefail

# ── Resolve skill dir ─────────────────────────────────────────────────────────

# When installed as a git hook, install.sh sets DOC_SYNC_SKILL_DIR.
# When run directly (tests, debugging), derive it from script location.
if [[ -n "${DOC_SYNC_SKILL_DIR:-}" ]]; then
  SKILL_DIR="$DOC_SYNC_SKILL_DIR"
else
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  SKILL_DIR="$(dirname "$SCRIPT_DIR")"
fi

# ── Locate document.md ────────────────────────────────────────────────────────

REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { exit 0; }
DOCUMENT_MD="$REPO_ROOT/document.md"

if [[ ! -f "$DOCUMENT_MD" ]]; then
  exit 0  # not installed in this repo — silent no-op
fi

# ── Parse sync_branches from document.md ─────────────────────────────────────

# Handles both:
#   sync_branches: [main, develop]   → main develop
#   sync_branches: all               → all
RAW="$(grep '^sync_branches:' "$DOCUMENT_MD" 2>/dev/null | sed 's/^sync_branches: *//' || true)"
RAW="$(echo "$RAW" | tr -d '[]')"  # strip brackets

if [[ -z "$RAW" ]]; then
  exit 0  # no sync_branches configured
fi

# Build a newline-separated list of branches (or the word "all")
if [[ "$RAW" == "all" ]]; then
  SYNC_BRANCHES="all"
else
  SYNC_BRANCHES="$(echo "$RAW" | tr ',' '\n' | tr -d ' ' | grep -v '^$')"
fi

# ── Read pushed refs from stdin ───────────────────────────────────────────────

TRIGGERED=0
TRIGGERED_BRANCH=""

while read -r _local_ref _local_sha remote_ref _remote_sha; do
  PUSHED_BRANCH="${remote_ref##refs/heads/}"

  if [[ "$SYNC_BRANCHES" == "all" ]]; then
    TRIGGERED=1
    TRIGGERED_BRANCH="$PUSHED_BRANCH"
    break
  fi

  while IFS= read -r configured_branch; do
    if [[ "$PUSHED_BRANCH" == "$configured_branch" ]]; then
      TRIGGERED=1
      TRIGGERED_BRANCH="$PUSHED_BRANCH"
      break
    fi
  done <<< "$SYNC_BRANCHES"

  [[ "$TRIGGERED" -eq 1 ]] && break
done

# ── Invoke AI if triggered ────────────────────────────────────────────────────

if [[ "$TRIGGERED" -eq 1 ]]; then
  echo "doc-sync: push to '$TRIGGERED_BRANCH' — syncing docs..."

  # INVOKE_AI_STUB: test-only escape hatch.
  # If set, touch the stub file instead of running invoke-ai.sh.
  if [[ -n "${INVOKE_AI_STUB:-}" ]]; then
    touch "$INVOKE_AI_STUB"
  else
    bash "$SKILL_DIR/scripts/invoke-ai.sh" "/doc-sync" \
      || echo "doc-sync: sync failed (non-blocking — check invoke-ai.sh)"
  fi
fi

exit 0  # always — never block a push

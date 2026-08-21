#!/usr/bin/env bash
# sync-remote.sh — copies an updated doc into a shared docs git repo and pushes
#
# Usage: sync-remote.sh <doc_file_path> <docs_repo_url>
#   doc_file_path — absolute path to the updated project doc (e.g. ~/Documents/Projects/my-app.md)
#   docs_repo_url — git remote URL of the shared docs repo
#
# Strategy:
#   - Use a persistent local clone at ~/.doc-sync/remotes/<repo-hash>/
#     so we pull instead of re-cloning on every sync (fast subsequent runs)
#   - Copy the updated doc into the clone
#   - Commit only if the doc changed (idempotent)
#   - Push
#   - Never clean up the clone — reuse it next time

set -euo pipefail

DOC_FILE="${1:-}"
DOCS_REPO="${2:-}"

# ── Validate args ─────────────────────────────────────────────────────────────

if [[ -z "$DOC_FILE" || -z "$DOCS_REPO" ]]; then
  echo "Usage: sync-remote.sh <doc_file_path> <docs_repo_url>" >&2
  exit 1
fi

if [[ ! -f "$DOC_FILE" ]]; then
  echo "Error: doc file not found: $DOC_FILE" >&2
  exit 1
fi

# ── Resolve clone dir ─────────────────────────────────────────────────────────

# Stable per-remote dir: ~/.doc-sync/remotes/<hash>/
# Hash is derived from the repo URL so different remotes get different dirs.
REPO_HASH="$(echo "$DOCS_REPO" | shasum -a 256 | cut -c1-12)"
CLONE_BASE="${DOC_SYNC_CLONE_DIR:-$HOME/.doc-sync/remotes}"
CLONE_DIR="$CLONE_BASE/$REPO_HASH"

LOG_PREFIX="doc-sync[sync-remote]"
log() { echo "$LOG_PREFIX: $*"; }

# ── Clone or pull ─────────────────────────────────────────────────────────────

if [[ -d "$CLONE_DIR/.git" ]]; then
  log "Pulling $DOCS_REPO..."
  git -C "$CLONE_DIR" pull --ff-only --quiet \
    || { log "Pull failed — attempting fresh clone"; rm -rf "$CLONE_DIR"; }
fi

if [[ ! -d "$CLONE_DIR/.git" ]]; then
  log "Cloning $DOCS_REPO..."
  mkdir -p "$CLONE_BASE"
  git clone --quiet "$DOCS_REPO" "$CLONE_DIR"
fi

# ── Copy doc into clone ───────────────────────────────────────────────────────

DOC_FILENAME="$(basename "$DOC_FILE")"
DEST="$CLONE_DIR/$DOC_FILENAME"

cp "$DOC_FILE" "$DEST"

# ── Commit if changed ─────────────────────────────────────────────────────────

git -C "$CLONE_DIR" add "$DOC_FILENAME"

# Check if there is actually anything to commit
if git -C "$CLONE_DIR" diff --cached --quiet; then
  log "No changes — doc is already up to date in remote repo."
  exit 0
fi

REPO_NAME="${DOC_FILENAME%.md}"
COMMIT_DATE="$(date -u '+%Y-%m-%d')"
COMMIT_MSG="docs: sync $REPO_NAME $COMMIT_DATE"

git -C "$CLONE_DIR" \
  -c user.name="doc-sync" \
  -c user.email="doc-sync@local" \
  commit --quiet -m "$COMMIT_MSG"

log "Committed: $COMMIT_MSG"

# ── Push ──────────────────────────────────────────────────────────────────────

log "Pushing to $DOCS_REPO..."
git -C "$CLONE_DIR" push --quiet

log "Done."

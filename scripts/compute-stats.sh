#!/usr/bin/env bash
# compute-stats.sh — snapshot docs_folder file stats and diff against stored Structure section
#
# Usage: compute-stats.sh <docs_folder> [document.md]
#
# Output (stdout):
#   Line 1:    SNAPSHOT_DATE=YYYY-MM-DD
#   Per entry: STATUS|relative_path|lines|last_modified
#   STATUS: new | changed | unchanged | stub | deleted
#
# "changed" = line count differs from stored snapshot (good-enough proxy for edits)
# "stub"    = file contains the stub placeholder ("Not yet documented")
# "deleted" = was in stored snapshot, not found on disk now
#
# Requires: bash 3.2+, awk, wc, find, stat (macOS or Linux)

set -euo pipefail

DOCS_FOLDER="${1:-}"
DOCUMENT_MD="${2:-}"
STUB_MARKER="Not yet documented"

if [[ -z "$DOCS_FOLDER" ]]; then
  echo "Usage: compute-stats.sh <docs_folder> [document.md]" >&2
  exit 1
fi

DOCS_FOLDER="${DOCS_FOLDER/#\~/$HOME}"

if [[ ! -d "$DOCS_FOLDER" ]]; then
  echo "Error: docs_folder not found: $DOCS_FOLDER" >&2
  exit 1
fi

TODAY="$(date -u +"%Y-%m-%d")"
echo "SNAPSHOT_DATE=$TODAY"

# ── Parse stored Structure snapshot from document.md ──────────────────────────
# Outputs: filename|linecount  (one per row)

SNAPSHOT="$(mktemp)"
SEEN="$(mktemp)"
trap "rm -f '$SNAPSHOT' '$SEEN'" EXIT

if [[ -n "$DOCUMENT_MD" && -f "$DOCUMENT_MD" ]]; then
  awk '
    /^### Structure/ { in_struct=1; next }
    in_struct && /^### /  { in_struct=0; next }
    in_struct && /^\|/ && !/^\|[- ]+-/ {
      line=$0
      gsub(/ /, "", line)
      n=split(line, cols, "|")
      if (n >= 3 && cols[2] != "" && cols[2] != "File") {
        print cols[2] "|" cols[3]
      }
    }
  ' "$DOCUMENT_MD" > "$SNAPSHOT"
fi

# ── File date helper ──────────────────────────────────────────────────────────

file_date() {
  local f="$1"
  if [[ "$(uname)" == "Darwin" ]]; then
    stat -f "%Sm" -t "%Y-%m-%d" "$f" 2>/dev/null || echo "—"
  else
    date -r "$f" +"%Y-%m-%d" 2>/dev/null || echo "—"
  fi
}

# ── Scan current .md files ────────────────────────────────────────────────────

while IFS= read -r filepath; do
  rel="${filepath#$DOCS_FOLDER/}"
  lines="$(wc -l < "$filepath" | tr -d ' ')"
  mdate="$(file_date "$filepath")"
  echo "$rel" >> "$SEEN"

  if grep -q "$STUB_MARKER" "$filepath" 2>/dev/null; then
    echo "stub|$rel|$lines|$mdate"
    continue
  fi

  stored="$(grep "^${rel}|" "$SNAPSHOT" 2>/dev/null | head -1 | cut -d'|' -f2 || true)"
  if [[ -z "$stored" ]]; then
    echo "new|$rel|$lines|$mdate"
  elif [[ "$stored" != "$lines" ]]; then
    echo "changed|$rel|$lines|$mdate"
  else
    echo "unchanged|$rel|$lines|$mdate"
  fi
done < <(find "$DOCS_FOLDER" -maxdepth 2 -name "*.md" | sort)

# ── Scan subdirectories (depth 1) ─────────────────────────────────────────────

while IFS= read -r dirpath; do
  rel="${dirpath#$DOCS_FOLDER/}/"
  mdate="$(file_date "$dirpath")"
  echo "$rel" >> "$SEEN"
  stored="$(grep "^${rel}|" "$SNAPSHOT" 2>/dev/null | head -1 | cut -d'|' -f2 || true)"
  if [[ -z "$stored" ]]; then
    echo "new|$rel|dir|$mdate"
  else
    echo "unchanged|$rel|dir|$mdate"
  fi
done < <(find "$DOCS_FOLDER" -mindepth 1 -maxdepth 1 -type d | sort)

# ── Detect deletions ──────────────────────────────────────────────────────────

while IFS='|' read -r stored_file stored_l; do
  [[ -z "$stored_file" ]] && continue
  if ! grep -qxF "$stored_file" "$SEEN" 2>/dev/null; then
    echo "deleted|$stored_file|—|—"
  fi
done < "$SNAPSHOT"

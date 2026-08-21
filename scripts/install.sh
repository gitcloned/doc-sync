#!/usr/bin/env bash
# install.sh — sets up doc-sync for the current git repo
#
# Usage: install.sh <docs_folder> <sync_branches> [categories] [docs_repo]
#   docs_folder   — path to central docs folder (e.g. ~/Documents/Projects/myapp/)
#   sync_branches — comma-separated branch names, or "all"
#   categories    — comma-separated: system,data,api,decisions,issues,ops
#                   defaults to "system,data,api,decisions,issues" if blank
#   docs_repo     — optional git remote URL for docs repo

set -euo pipefail

DOCS_FOLDER="${1:-}"
SYNC_BRANCHES="${2:-}"
CATEGORIES="${3:-}"
DOCS_REPO="${4:-}"

# Default categories if not provided
if [[ -z "$CATEGORIES" ]]; then
  CATEGORIES="system,data,api,decisions,issues"
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$(dirname "$SCRIPT_DIR")"

# ── 1. Validate args ──────────────────────────────────────────────────────────

if [[ -z "$DOCS_FOLDER" || -z "$SYNC_BRANCHES" ]]; then
  echo "Usage: install.sh <docs_folder> <sync_branches> [docs_repo]" >&2
  exit 1
fi

# ── 2. Validate git repo ──────────────────────────────────────────────────────

if ! git rev-parse --git-dir > /dev/null 2>&1; then
  echo "Error: not a git repository. Run from inside a git repo." >&2
  exit 1
fi

REPO_ROOT="$(git rev-parse --show-toplevel)"
GIT_DIR="$(git rev-parse --git-dir)"

# ── 3. Expand ~ and create docs folder ───────────────────────────────────────

DOCS_FOLDER="${DOCS_FOLDER/#\~/$HOME}"
mkdir -p "$DOCS_FOLDER"

# ── 4. Write document.md ──────────────────────────────────────────────────────

DOCUMENT_MD="$REPO_ROOT/document.md"

# Format sync_branches: "main,develop" → "main, develop" (or keep "all" as-is)
if [[ "$SYNC_BRANCHES" == "all" ]]; then
  BRANCHES_VALUE="all"
else
  BRANCHES_VALUE="[$(echo "$SYNC_BRANCHES" | sed 's/,/, /g')]"
fi

# ── category helpers ──────────────────────────────────────────────────────────

REPO_NAME="$(basename "$REPO_ROOT")"

category_rule() {
  case "$1" in
    system)    echo "- Document the system architecture — component structure, tech stack, and key technology choices with rationale" ;;
    data)      echo "- Keep a data model section current with key entities, fields, and storage decisions" ;;
    api)       echo "- Log API contract changes — endpoints added, modified, or removed; include auth requirements and query params" ;;
    decisions) echo "- Record architectural decisions with rationale — what was decided, why, and what alternatives were ruled out" ;;
    issues)    echo "- Record non-obvious bugs fixed with a short root cause note" ;;
    ops)       echo "- Document deployment process, environment variables, and operational runbook steps" ;;
    *)         echo "- Document: $1" ;;
  esac
}

category_title() {
  case "$1" in
    system)    echo "System" ;;
    data)      echo "Data Model" ;;
    api)       echo "API" ;;
    decisions) echo "Decisions" ;;
    issues)    echo "Issues" ;;
    ops)       echo "Operations" ;;
    *)         echo "$1" ;;
  esac
}

category_description() {
  case "$1" in
    system)    echo "Architecture, component structure, tech stack" ;;
    data)      echo "Entities, fields, storage decisions" ;;
    api)       echo "Endpoint contracts, auth, query params" ;;
    decisions) echo "Choices made and why, alternatives ruled out" ;;
    issues)    echo "Non-obvious bugs fixed, root causes" ;;
    ops)       echo "Deployment, environment variables, runbooks" ;;
    *)         echo "" ;;
  esac
}

# ── 4. Write document.md ──────────────────────────────────────────────────────

TODAY="$(date -u +"%Y-%m-%d")"
IFS=',' read -ra CATEGORY_LIST <<< "$CATEGORIES"

{
  echo "# Document Config"
  echo ""
  echo "docs_folder: $DOCS_FOLDER"
  echo "sync_branches: $BRANCHES_VALUE"
  [[ -n "$DOCS_REPO" ]] && echo "docs_repo: $DOCS_REPO"
  echo "categories: [$CATEGORIES]"
  echo ""
  echo "## Documentation Style"
  echo ""
  echo "- Short bullets, not paragraphs — one idea per line"
  echo "- Tables for structured data (entities, endpoints, dependencies)"
  echo "- Decisions in one line: \"Chose X over Y — reason\""
  echo "- Plain English — no jargon without a plain explanation"
  echo "- Simple flow diagrams when useful: A → B → C in a code block"
  echo ""
  echo "## Documentation Rules"
  echo ""

  for cat in "${CATEGORY_LIST[@]}"; do
    cat="$(echo "$cat" | tr -d ' ' | tr '[:upper:]' '[:lower:]')"
    category_rule "$cat"
  done
  echo ""
  echo "## Documentation Exclusions"
  echo ""
  echo "- Do not document internal implementation details — only interfaces and decisions"
  echo ""
  echo "## Documentation Index"
  echo ""
  echo "### Structure"
  echo "*Snapshot: $TODAY*"
  echo ""
  echo "| File | Lines | Last modified | Since last sync |"
  echo "|---|---|---|---|"
  echo ""
  echo "### Semantic Map"
  echo ""
  echo "| Category | File(s) | Topics | Last synced |"
  echo "|---|---|---|---|"

  for cat in "${CATEGORY_LIST[@]}"; do
    cat="$(echo "$cat" | tr -d ' ' | tr '[:upper:]' '[:lower:]')"
    echo "| $cat | ${cat}.md | — | — |"
  done
} > "$DOCUMENT_MD"

echo "Created: $DOCUMENT_MD"

# ── 4b. Create per-category stub files and README ─────────────────────────────

# <repo-name>.md — entry point TOC (named after the project, not README)
ENTRY_FILE="$DOCS_FOLDER/${REPO_NAME}.md"

{
  echo "# $REPO_NAME"
  echo ""
  echo "| | |"
  echo "|---|---|"
  for cat in "${CATEGORY_LIST[@]}"; do
    cat="$(echo "$cat" | tr -d ' ' | tr '[:upper:]' '[:lower:]')"
    title="$(category_title "$cat")"
    desc="$(category_description "$cat")"
    echo "| [$title](${cat}.md) | $desc |"
  done
  echo ""
  echo "*Maintained by doc-sync. Run \`/doc-sync\` to update.*"
} > "$ENTRY_FILE"

echo "Created: $ENTRY_FILE"

# One stub file per category
for cat in "${CATEGORY_LIST[@]}"; do
  cat="$(echo "$cat" | tr -d ' ' | tr '[:upper:]' '[:lower:]')"
  title="$(category_title "$cat")"
  desc="$(category_description "$cat")"
  stub_file="$DOCS_FOLDER/${cat}.md"

  # Don't overwrite if file already has real content (beyond stub marker)
  if [[ -f "$stub_file" ]] && ! grep -q "Not yet documented" "$stub_file" 2>/dev/null; then
    echo "Skipped (has content): $stub_file"
    continue
  fi

  {
    echo "# $REPO_NAME — $title"
    echo ""
    echo "$desc."
    echo ""
    echo "*Not yet documented. Run \`/doc-sync full\` to generate.*"
    echo ""
    echo "---"
    echo ""
    echo "[← Back to index](${REPO_NAME}.md)"
  } > "$stub_file"

  echo "Created: $stub_file"
done

# ── 4c. Populate Structure section with initial file stats ────────────────────

SCRIPT_DIR_CS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Gather current stats for all files just created
STRUCTURE_ROWS=""
while IFS= read -r line; do
  [[ "$line" == SNAPSHOT_DATE=* ]] && continue
  IFS='|' read -r status rel lines mdate <<< "$line"
  STRUCTURE_ROWS="${STRUCTURE_ROWS}| $rel | $lines | $mdate | — |"$'\n'
done < <(bash "$SCRIPT_DIR_CS/compute-stats.sh" "$DOCS_FOLDER")

# Rewrite the Structure section in document.md with actual stats
python3 - "$DOCUMENT_MD" "$STRUCTURE_ROWS" << 'PYEOF'
import sys, re

doc_path = sys.argv[1]
rows = sys.argv[2]

with open(doc_path, 'r') as f:
    content = f.read()

# Replace the empty structure table with one that has rows
old_table = "| File | Lines | Last modified | Since last sync |\n|---|---|---|---|"
new_table = "| File | Lines | Last modified | Since last sync |\n|---|---|---|---|\n" + rows.rstrip()
content = content.replace(old_table, new_table, 1)

with open(doc_path, 'w') as f:
    f.write(content)
PYEOF

echo "Updated: Structure section in $DOCUMENT_MD"

# ── 5. Write post-push hook ───────────────────────────────────────────────────

HOOK_FILE="$GIT_DIR/hooks/post-push"

# Warn if a post-push hook already exists and is not ours
if [[ -f "$HOOK_FILE" ]] && ! grep -q "doc-sync" "$HOOK_FILE" 2>/dev/null; then
  echo "Warning: a post-push hook already exists at $HOOK_FILE and is not from doc-sync." >&2
  echo "         Appending doc-sync block to existing hook." >&2
  echo "" >> "$HOOK_FILE"
  APPEND_ONLY=1
else
  APPEND_ONLY=0
fi

write_hook_body() {
  cat << HOOK
#!/usr/bin/env bash
# doc-sync post-push hook — reinstall to update
# SKILL_DIR is the absolute path to the doc-sync skill at install time.

set -uo pipefail

DOC_SYNC_SKILL_DIR="$SKILL_DIR"
REPO_ROOT="\$(git rev-parse --show-toplevel)"
DOCUMENT_MD="\$REPO_ROOT/document.md"

if [[ ! -f "\$DOCUMENT_MD" ]]; then
  exit 0  # not installed in this repo
fi

# Parse sync_branches from document.md
SYNC_BRANCHES="\$(grep '^sync_branches:' "\$DOCUMENT_MD" 2>/dev/null \
  | sed 's/sync_branches: //' \
  | tr -d '[]' \
  | tr ',' '\n' \
  | tr -d ' ')"

[[ -z "\$SYNC_BRANCHES" ]] && exit 0

# Read pushed refs from stdin: <local-ref> <local-sha> <remote-ref> <remote-sha>
TRIGGERED=0
while read -r _local_ref _local_sha remote_ref _remote_sha; do
  PUSHED_BRANCH="\${remote_ref##refs/heads/}"

  if [[ "\$SYNC_BRANCHES" == "all" ]]; then
    TRIGGERED=1
    break
  fi

  while IFS= read -r branch; do
    [[ "\$PUSHED_BRANCH" == "\$branch" ]] && TRIGGERED=1 && break
  done <<< "\$SYNC_BRANCHES"

  [[ "\$TRIGGERED" -eq 1 ]] && break
done

if [[ "\$TRIGGERED" -eq 1 ]]; then
  echo "doc-sync: syncing docs for branch '\$PUSHED_BRANCH'..."
  bash "\$DOC_SYNC_SKILL_DIR/scripts/invoke-ai.sh" "/doc-sync" \
    || echo "doc-sync: sync failed (non-blocking)"
fi

exit 0  # never block a push
HOOK
}

if [[ "$APPEND_ONLY" -eq 1 ]]; then
  write_hook_body >> "$HOOK_FILE"
else
  write_hook_body > "$HOOK_FILE"
fi

chmod +x "$HOOK_FILE"
echo "Created: $HOOK_FILE"

# ── 6. Summary ────────────────────────────────────────────────────────────────

echo ""
echo "doc-sync installed."
echo "  Repo:          $REPO_ROOT"
echo "  Docs folder:   $DOCS_FOLDER"
echo "  Sync branches: $SYNC_BRANCHES"
[[ -n "$DOCS_REPO" ]] && echo "  Docs repo:     $DOCS_REPO"
echo ""
echo "Edit $DOCUMENT_MD to customise documentation rules."
echo "Run '/doc-sync full' to generate an initial project doc."

#!/usr/bin/env bats
# Tests for scripts/install.sh

setup() {
  TEST_REPO="$(mktemp -d)"
  git -C "$TEST_REPO" init -q
  git -C "$TEST_REPO" commit --allow-empty -m "initial" -q

  DOCS_FOLDER="$(mktemp -d)"
  SKILL_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
}

teardown() {
  rm -rf "$TEST_REPO" "$DOCS_FOLDER"
}

@test "creates document.md in repo root" {
  cd "$TEST_REPO"
  run bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  [ "$status" -eq 0 ]
  [ -f "$TEST_REPO/document.md" ]
}

@test "document.md contains correct docs_folder" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  grep -q "docs_folder: $DOCS_FOLDER" "$TEST_REPO/document.md"
}

@test "document.md contains correct sync_branches (single)" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  grep -q "sync_branches: \[main\]" "$TEST_REPO/document.md"
}

@test "document.md contains correct sync_branches (multiple)" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main,develop"
  grep -q "sync_branches: \[main, develop\]" "$TEST_REPO/document.md"
}

@test "document.md handles sync_branches: all" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "all"
  grep -q "sync_branches: all" "$TEST_REPO/document.md"
}

@test "creates .git/hooks/post-push" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  [ -f "$TEST_REPO/.git/hooks/post-push" ]
}

@test "post-push hook is executable" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  [ -x "$TEST_REPO/.git/hooks/post-push" ]
}

@test "hook contains doc-sync marker" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  grep -q "doc-sync" "$TEST_REPO/.git/hooks/post-push"
}

@test "hook contains correct SKILL_DIR" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  grep -q "DOC_SYNC_SKILL_DIR=\"$SKILL_ROOT\"" "$TEST_REPO/.git/hooks/post-push"
}

@test "aborts if not a git repo" {
  NOT_A_REPO="$(mktemp -d)"
  cd "$NOT_A_REPO"
  run bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  [ "$status" -ne 0 ]
  rm -rf "$NOT_A_REPO"
}

@test "skips docs_repo line in document.md when blank" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "" ""
  run grep "docs_repo:" "$TEST_REPO/document.md"
  [ "$status" -ne 0 ]
}

@test "includes docs_repo line in document.md when provided" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "" "git@github.com:org/docs.git"
  grep -q "docs_repo: git@github.com:org/docs.git" "$TEST_REPO/document.md"
}

@test "creates docs_folder if it does not exist" {
  NEW_FOLDER="$(mktemp -d)/new-docs"
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$NEW_FOLDER" "main"
  [ -d "$NEW_FOLDER" ]
  rm -rf "$NEW_FOLDER"
}

@test "expands tilde in docs_folder path" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "~/Documents/Projects/" "main"
  grep -q "docs_folder: $HOME/Documents/Projects/" "$TEST_REPO/document.md"
}

@test "appends to existing post-push hook instead of overwriting" {
  cd "$TEST_REPO"
  echo "#!/usr/bin/env bash" > "$TEST_REPO/.git/hooks/post-push"
  echo "# existing hook" >> "$TEST_REPO/.git/hooks/post-push"
  chmod +x "$TEST_REPO/.git/hooks/post-push"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  grep -q "existing hook" "$TEST_REPO/.git/hooks/post-push"
  grep -q "doc-sync" "$TEST_REPO/.git/hooks/post-push"
}

# ── Category tests ────────────────────────────────────────────────────────────

@test "default categories written when none specified" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  grep -q "categories: \[system,data,api,decisions,issues\]" "$TEST_REPO/document.md"
}

@test "custom categories written to document.md" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "system,api"
  grep -q "categories: \[system,api\]" "$TEST_REPO/document.md"
}

@test "system category generates correct rule" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "system"
  grep -q "system architecture" "$TEST_REPO/document.md"
}

@test "data category generates correct rule" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "data"
  grep -q "data model" "$TEST_REPO/document.md"
}

@test "api category generates correct rule" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "api"
  grep -q "API contract" "$TEST_REPO/document.md"
}

@test "decisions category generates correct rule" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "decisions"
  grep -q "architectural decisions" "$TEST_REPO/document.md"
}

@test "issues category generates correct rule" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "issues"
  grep -q "bugs fixed" "$TEST_REPO/document.md"
}

@test "ops category generates correct rule" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "ops"
  grep -q "deployment process" "$TEST_REPO/document.md"
}

@test "ops not included in default categories" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  run grep "deployment process" "$TEST_REPO/document.md"
  [ "$status" -ne 0 ]
}

@test "always adds implementation detail exclusion regardless of categories" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "system"
  grep -q "Do not document internal implementation" "$TEST_REPO/document.md"
}

# ── Multi-file structure tests ─────────────────────────────────────────────────

@test "creates <repo-name>.md entry point in docs_folder" {
  cd "$TEST_REPO"
  REPO_NAME="$(basename "$TEST_REPO")"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  [ -f "$DOCS_FOLDER/${REPO_NAME}.md" ]
}

@test "entry point contains links to default category files" {
  cd "$TEST_REPO"
  REPO_NAME="$(basename "$TEST_REPO")"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  grep -q "system.md" "$DOCS_FOLDER/${REPO_NAME}.md"
  grep -q "data.md" "$DOCS_FOLDER/${REPO_NAME}.md"
  grep -q "api.md" "$DOCS_FOLDER/${REPO_NAME}.md"
  grep -q "decisions.md" "$DOCS_FOLDER/${REPO_NAME}.md"
  grep -q "issues.md" "$DOCS_FOLDER/${REPO_NAME}.md"
}

@test "creates stub file for each default category" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  [ -f "$DOCS_FOLDER/system.md" ]
  [ -f "$DOCS_FOLDER/data.md" ]
  [ -f "$DOCS_FOLDER/api.md" ]
  [ -f "$DOCS_FOLDER/decisions.md" ]
  [ -f "$DOCS_FOLDER/issues.md" ]
}

@test "creates stub file for custom categories only" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "system,ops"
  [ -f "$DOCS_FOLDER/system.md" ]
  [ -f "$DOCS_FOLDER/ops.md" ]
  run bash -c "[ -f '$DOCS_FOLDER/data.md' ]"
  [ "$status" -ne 0 ]
}

@test "stub files contain back link to repo-name entry point" {
  cd "$TEST_REPO"
  REPO_NAME="$(basename "$TEST_REPO")"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "system"
  grep -q "${REPO_NAME}.md" "$DOCS_FOLDER/system.md"
}

@test "stub files contain not-yet-documented marker" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "system"
  grep -q "Not yet documented" "$DOCS_FOLDER/system.md"
}

@test "stub files contain category description" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "system"
  grep -q "Architecture" "$DOCS_FOLDER/system.md"
}

@test "does not overwrite stub with real content" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "system"
  echo "# Real content" > "$DOCS_FOLDER/system.md"
  echo "Some real docs here" >> "$DOCS_FOLDER/system.md"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "system"
  grep -q "Real content" "$DOCS_FOLDER/system.md"
}

@test "document.md contains Documentation Index section" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  grep -q "## Documentation Index" "$TEST_REPO/document.md"
}

@test "Documentation Index has Structure subsection" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  grep -q "### Structure" "$TEST_REPO/document.md"
}

@test "Documentation Index has Semantic Map subsection" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  grep -q "### Semantic Map" "$TEST_REPO/document.md"
}

@test "Structure section has Lines column" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "system"
  grep -q "Lines" "$TEST_REPO/document.md"
}

@test "Structure section is populated with file stats on install" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "system"
  grep -q "system.md" "$TEST_REPO/document.md"
}

@test "Semantic Map has Topics column" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "system"
  grep -q "Topics" "$TEST_REPO/document.md"
}

@test "Semantic Map lists all default categories" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main"
  grep -q "system" "$TEST_REPO/document.md"
  grep -q "data" "$TEST_REPO/document.md"
  grep -q "api" "$TEST_REPO/document.md"
  grep -q "decisions" "$TEST_REPO/document.md"
  grep -q "issues" "$TEST_REPO/document.md"
}

@test "Semantic Map shows dash for topics and last synced on fresh install" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "system"
  grep -q "| system | system.md | — | — |" "$TEST_REPO/document.md"
}

@test "Structure snapshot date is set on install" {
  cd "$TEST_REPO"
  bash "$SKILL_ROOT/scripts/install.sh" "$DOCS_FOLDER" "main" "system"
  grep -q "Snapshot:" "$TEST_REPO/document.md"
}

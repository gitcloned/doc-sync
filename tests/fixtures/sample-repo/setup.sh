#!/usr/bin/env bash
# setup.sh — creates a reproducible test git repo with realistic commits
#
# Usage: setup.sh <target-dir>
#   Creates a git repo at <target-dir> with scripted commits that simulate
#   a real project (auth system, data model, API changes, bug fixes).
#
# Used by run_ai_smoke.sh to create a known, stable input for AI output testing.

set -euo pipefail

TARGET="${1:-$(mktemp -d)}"

echo "Setting up sample repo at $TARGET..."

git init -q "$TARGET"
cd "$TARGET"
git config user.email "test@doc-sync.local"
git config user.name "Doc Sync Test"

# Commit 1 — project scaffold
mkdir -p src
echo "# Sample App" > README.md
echo "node_modules/" > .gitignore
git add .
git commit -q -m "feat: initial project scaffold"

# Commit 2 — data model
cat > src/models.py << 'EOF'
# User model
# Fields: id (uuid), email (str), created_at (datetime), role (enum: admin|user)

# Project model
# Fields: id (uuid), name (str), owner_id (uuid FK User), created_at (datetime)
EOF
git add .
git commit -q -m "feat: add User and Project data models"

# Commit 3 — auth decision
cat > src/auth.py << 'EOF'
# Auth: JWT-based, 24h expiry
# Decision: chose JWT over sessions because the app is stateless / API-first.
# Library: python-jose
EOF
git add .
git commit -q -m "feat: add JWT auth (chose over sessions for stateless API)"

# Commit 4 — API endpoints
cat > src/api.py << 'EOF'
# POST /api/projects     — create project
# GET  /api/projects     — list projects (paginated)
# GET  /api/projects/:id — get project
# DELETE /api/projects/:id — delete project (owner only)
EOF
git add .
git commit -q -m "feat: add project CRUD API endpoints"

# Commit 5 — third-party dependency
echo "sendgrid==6.9.7" > requirements.txt
cat >> src/api.py << 'EOF'

# Email: SendGrid chosen over SES — simpler SDK, no AWS dependency.
EOF
git add .
git commit -q -m "feat: add SendGrid for transactional email"

# Commit 6 — bug fix (non-obvious)
cat >> src/auth.py << 'EOF'

# Fix: token expiry was being calculated in local time instead of UTC.
# Manifested as tokens expiring 5.5h early for IST users.
EOF
git add .
git commit -q -m "fix: token expiry now uses UTC (was causing early expiry for non-UTC timezones)"

# Commit 7 — API change
cat >> src/api.py << 'EOF'

# BREAKING: GET /api/projects now requires ?page= param (was optional, defaulted to 1).
# Changed to enforce explicit pagination after performance issues at scale.
EOF
git add .
git commit -q -m "feat: make pagination explicit on GET /api/projects (breaking change)"

echo "Sample repo ready at $TARGET"
echo "Commits:"
git log --oneline

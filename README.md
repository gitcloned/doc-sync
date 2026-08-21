# doc-sync

Maintains structured, human-readable project documentation across sessions —
triggered by git push, governed by per-repo rules, installable on any AI coding tool.

Built to the [Agent Skills open standard](https://agentskills.io) — works with
Claude Code, OpenAI Codex, GitHub Copilot, Cursor, Gemini CLI, and 35+ others.

## Install

```
/skill install doc-sync
/doc-sync install
```

## Usage

```
/doc-sync           — sync docs based on recent commits
/doc-sync full      — regenerate full project doc from scratch
```

## How it works

1. `install` writes a `document.md` to your repo root and a `post-push` git hook
2. On every push to configured branches, the hook invokes the AI to sync docs
3. The AI reads your `document.md` rules, analyses recent commits, and updates the project doc
4. Optionally pushes the doc to a shared GitHub repo for team access

## document.md

Each repo has a `document.md` that controls what gets documented:

```markdown
# Document Config

docs_folder: ~/Documents/Projects/
sync_branches: [main, develop]
docs_repo: git@github.com:org/docs.git   # optional

## Documentation Rules

- Document architectural decisions with rationale
- Keep a data model section current
- Log API contract changes
- Note third-party dependencies and why chosen
```

See `references/document-md-format.md` for the full format reference.

## Development

```bash
# Run shell script tests (fast)
bats tests/

# Run AI smoke tests (slow, requires AI harness)
bash tests/run_ai_smoke.sh
```

See `TESTING.md` for the full testing strategy.

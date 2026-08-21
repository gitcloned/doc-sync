# Document Config

docs_folder: /Users/ashishjain/Documents/Projects/Projects/my-claude/project-doc-mananger
sync_branches: [main]
categories: [system,data,ops]

## Documentation Style

- Short bullets, not paragraphs — one idea per line
- Tables for structured data (entities, endpoints, dependencies)
- Decisions in one line: "Chose X over Y — reason"
- Plain English — no jargon without a plain explanation
- Simple flow diagrams when useful: A → B → C in a code block

## Documentation Rules

- Document the system architecture — component structure, tech stack, and key technology choices with rationale
- Keep a data model section current with key entities, fields, and storage decisions
- Document deployment process, environment variables, and operational runbook steps

## Documentation Exclusions

- Do not document internal implementation details — only interfaces and decisions

## Documentation Index

### Structure
*Snapshot: 2026-08-07*

| File | Lines | Last modified | Since last sync |
|---|---|---|---|
| data.md | 26 | 2026-08-07 | +17 lines |
| doc-sync.md | 9 | 2026-08-07 | unchanged |
| ops.md | 49 | 2026-08-07 | +40 lines |
| Project document manager.md | 134 | 2026-08-04 | new |
| system.md | 47 | 2026-08-07 | +38 lines |

### Semantic Map

| Category | File(s) | Topics | Last synced |
|---|---|---|---|
| system | Project document manager.md, system.md | What it does, Components, Source layout, Distribution | 2026-08-07 |
| data | data.md | Key files, State in document.md, No shared state | 2026-08-07 |
| ops | Project document manager.md, ops.md | Developer install, Per-repo init, Running a sync, Remote sync | 2026-08-07 |

# document.md Format Reference

`document.md` lives in the repo root. It controls where docs are stored, which categories
to track, how they should be written, and what to leave out.

Commit it to the repo — it's team configuration, not personal.

---

## Full example

```markdown
# Document Config

docs_folder: ~/Documents/Projects/myteam/my-app/
sync_branches: [main]
docs_repo: git@github.com:org/docs.git
categories: [system, data, api, decisions, issues]

## Documentation Style

- Short bullets, not paragraphs — one idea per line
- Tables for structured data (entities, endpoints, dependencies)
- Decisions in one line: "Chose X over Y — reason"
- Plain English — no jargon without a plain explanation
- Simple flow diagrams when useful: A → B → C in a code block

## Documentation Rules

- Document the system architecture — component structure, tech stack, and key technology choices with rationale
- Keep a data model section current with key entities, fields, and storage decisions
- Log API contract changes — endpoints added, modified, or removed; include auth requirements and query params
- Record architectural decisions with rationale — what was decided, why, and what alternatives were ruled out
- Record non-obvious bugs fixed with a short root cause note

## Documentation Exclusions

- Do not document internal implementation details — only interfaces and decisions
- Skip test infrastructure — only document what ships

## Documentation Index

### Structure
*Snapshot: 2026-08-05*

| File | Lines | Last modified | Since last sync |
|---|---|---|---|
| system.md | 42 | 2026-08-05 | +12 lines |
| data.md | 38 | 2026-08-05 | new |
| api.md | 55 | 2026-08-05 | new |
| decisions.md | 29 | 2026-08-05 | new |
| issues.md | 7 | 2026-08-05 | — |

### Semantic Map

| Category | File(s) | Topics | Last synced |
|---|---|---|---|
| system | system.md | FastAPI, MongoDB, React, Workers | 2026-08-05 |
| data | data.md | Project, Call, Rubric, Transcript | 2026-08-05 |
| api | api.md | Projects CRUD, Calls, Dashboard | 2026-08-05 |
| decisions | decisions.md | MongoDB, Firebase Auth, Sarvam STT | 2026-08-05 |
| issues | issues.md | — | — |
```

---

## Config fields

### `docs_folder` (required)

Where the category doc files are written.

```
docs_folder: ~/Documents/Projects/fluento/my-app/
```

- Supports `~` expansion
- Folder is created automatically if it doesn't exist
- Each category gets its own file: `<docs_folder>/<category>.md`
- A `<repo-name>.md` entry point (named after the project) with links to all files is also created

---

### `sync_branches` (required)

Which branches trigger a reminder on `git push`.

```
sync_branches: [main]              # single branch
sync_branches: [main, develop]     # multiple branches
sync_branches: all                 # every branch
```

---

### `docs_repo` (optional)

Git remote to push docs into after each sync — for team sharing.

```
docs_repo: git@github.com:org/docs.git
```

Leave blank or omit to skip remote sync.

---

### `categories` (required)

Which types of content doc-sync maintains. Auto-generated from your selection at install.

| Category | Covers |
|---|---|
| `system` | Architecture, component structure, tech stack choices |
| `data` | Data model, entities, fields, storage decisions |
| `api` | Endpoint contracts, auth, query params |
| `decisions` | Choices made and why, alternatives ruled out |
| `issues` | Non-obvious bugs fixed, root causes |
| `ops` | Deployment, environment variables, runbooks |

Default: `system, data, api, decisions, issues` (all except `ops`).

---

## Documentation Style

Defaults generated at install. Used when there are no existing docs to learn from.

**If you have existing docs in the folder, the AI learns your style from them and follows that — these defaults become secondary.** Edit this section if you want to override what the AI observes from your writing.

| Rule | Why |
|---|---|
| Short bullets, not paragraphs | Humans scan, not read |
| Tables for structured data | Entities, endpoints, dependencies are always tabular |
| Decisions in one line | "Chose X over Y — reason" is all you need |
| Plain English | If a non-technical teammate can't follow it, simplify |
| Simple flow diagrams | `A → B → C` in a code block beats a full UML diagram |

---

## Documentation Rules

What to document per category, one rule per bullet. Generated at install from your category selection.
Add, remove, or reword to fit the project.

**Tips for good rules:**
- Be specific — "document API endpoints added or removed" beats "document API changes"
- Name the format — "list as a table with columns: name, purpose, why chosen"
- One instruction per bullet

---

## Documentation Exclusions

Hard stops — the AI never documents anything that matches an exclusion, regardless of Rules.

**Tips:**
- "Do not document internal helper functions"
- "Skip test infrastructure — only document what ships"
- "Never include code snippets — only describe interfaces"

---

## Documentation Index

Maintained automatically by doc-sync after each sync. Do not edit by hand. Contains two subsections.

---

### Structure

A deterministic filesystem snapshot. doc-sync runs `compute-stats.sh` before every sync to diff the current state of docs_folder against this snapshot. The diff drives what gets re-scanned — it's never guesswork.

| Column | Meaning |
|---|---|
| File | Filename relative to docs_folder (directories listed with trailing `/`) |
| Lines | Line count at last sync — compared against current file to detect changes |
| Last modified | File modification date |
| Since last sync | Change summary: `new`, `+N lines`, `-N lines`, `unchanged`, or `—` (first sync) |

**How the diff works:** `compute-stats.sh` compares the current line count of every file against the stored Lines column. If they differ → `changed`. If the file wasn't in the snapshot → `new`. If the snapshot lists a file that no longer exists on disk → `deleted`. Files containing the stub placeholder → `stub`. Everything else → `unchanged`.

**On each sync**, the Structure section is replaced with a fresh snapshot from `compute-stats.sh` after writing.

---

### Semantic Map

The AI-maintained mapping of which category's content lives in which file(s). This is a verified map, not a prescription — it reflects where content actually is, not where doc-sync originally put it.

| Column | Meaning |
|---|---|
| Category | One of the configured categories |
| File(s) | The actual file(s) where this category's content lives — comma-separated if content spans multiple files. Corrected automatically if you rename or move files. |
| Topics | Short comma-separated list of the main headings now in the file — updated whenever the file is written or re-scanned; kept from previous sync for unchanged files |
| Last synced | Date of the last successful write — `—` means not yet generated |

**The map is ground truth after verification.** On each sync, doc-sync uses the Structure diff to decide which files to re-scan (only `new`, `changed`, `deleted`). Unchanged files keep their existing map entry. After verification, the Semantic Map drives all writing decisions.

**Drift is corrected automatically.** If you rename `system.md` → `architecture.md`, the next sync detects `system.md` as deleted and `architecture.md` as new, reads it, and updates the map to `system → architecture.md`.

---

## Editing after install

`document.md` is plain markdown — edit it directly. Changes take effect at the next `/doc-sync` run.

- Change `categories:` then update `## Documentation Rules` and `## Documentation Index` to match
- Add project-specific exclusions to `## Documentation Exclusions`
- Adjust `## Documentation Style` if the defaults don't fit your team's voice
- The `## Documentation Index` is managed by doc-sync — don't edit it manually

---
name: doc-sync
description: >
  Maintains structured, human-readable project documentation across sessions.
  Run /doc-sync to update docs for the current repo based on what changed in this session.
  Run /doc-sync install to set up a repo.
  Activate when the user runs /doc-sync or /doc-sync install.
license: MIT
compatibility: "Requires git."
metadata:
  author: doc-sync
  version: 0.2.0
---

# doc-sync

Maintains structured project documentation that survives session crashes, stays fresh
as code evolves, and is readable by both humans and AI.

## Commands

- `/doc-sync install` — set up doc-sync for the current repo
- `/doc-sync` — update docs based on what the diff shows needs doing

---

## Install

When the user runs `/doc-sync install`:

1. Check the current directory is a git repo. If not, tell the user and stop.
2. Ask: "Where should the doc for THIS project be saved? (e.g. ~/Documents/Projects/fluento/my-app/)"
   — This is the full path to the folder for this specific project's docs, not a root folder.
3. Ask which categories to document. Present this list and ask the user to select:

   Which categories should doc-sync maintain?

   - [x] System     — architecture, component structure, tech stack choices
   - [x] Data       — data model, entities, fields, storage decisions
   - [x] API        — endpoint contracts, auth, query params
   - [x] Decisions  — choices made and why, alternatives ruled out
   - [x] Issues     — non-obvious bugs fixed, root causes
   - [ ] Ops        — deployment, environment variables, runbooks

   Default is all except Ops. Accept the defaults or ask the user which to add/remove.
   Collect the selection as a comma-separated lowercase string: e.g. "system,data,api,decisions,issues"

4. Ask: "Optional: GitHub repo URL to sync docs to? (leave blank to skip)"
5. Run the install script: `bash <skill-dir>/scripts/install.sh "<docs_folder>" "main" "<categories>" "<docs_repo>"`
6. Tell the user: "doc-sync installed. Run '/doc-sync' to generate the first doc."

---

## Sync

When the user runs `/doc-sync`:

### Step 1 — Read config

**Check for document.md first.** Run `ls <repo-root>/document.md`. If the file does not exist:

Output this exact message and nothing else:
> No `document.md` found in this repo. Run `/doc-sync install` to set up doc-sync here.

Then stop. Do not investigate why it is missing. Do not ask the user if they want help. Do not run any other commands. The session ends here.

Read `document.md` from the repo root using the Read tool. Extract exactly what is written — do not recall from memory or prior context:
- `docs_folder` — where the category files live
- `docs_repo` — optional remote git repo to push to
- `## Documentation Style` — how to write
- `## Documentation Rules` — what to include per category
- `## Documentation Exclusions` — what to leave out
- `## Documentation Index` — the stored Structure snapshot and Semantic Map

Everything you know about this project's docs comes from reading document.md right now. Prior session context does not count.

### Step 1.5 — Compute filesystem diff

**Run the script.** Do not skip this step. Do not infer file statuses from memory or the stored index.

```
bash <skill-dir>/scripts/compute-stats.sh "<docs_folder>" "<repo-root>/document.md"
```

Read every line of the actual script output. The output is the only source of truth for what files exist and what their status is. If the script fails or produces no output, stop and report the error.

Build the change set strictly from the script output — one entry per line:
- `SNAPSHOT_DATE=YYYY-MM-DD` — ignore this line
- `STATUS|file|lines|date` — one entry per file/dir

| Status | Meaning | Action |
|---|---|---|
| `new` | File on disk, not in stored snapshot | Read the file, add to Semantic Map |
| `changed` | Line count differs from stored snapshot | Read the file, re-verify mapping |
| `deleted` | In stored snapshot, not found on disk | Remove or migrate Semantic Map entry |
| `stub` | Contains "Not yet documented" placeholder | Generate content for this category |
| `unchanged` | Line count matches stored snapshot | Keep existing mapping — do not re-read |

Show the raw change set to the user as part of the scan report in Step 4. Do not add, remove, or reinterpret entries.

### Step 2 — Verify index using diff and map semantically

**This step runs on every sync. It produces a verified, corrected semantic map — not documentation content. Never skip it.**

**2a — Start with the index as a hint**

Use the `## Documentation Index` you read from document.md in Step 1 — not from memory, not from a previous session. The Semantic Map tells you which file covers each category and when it was last synced. Treat it as a cache — correct until proven otherwise by the Step 1.5 diff.

**2b — Apply the diff to update the map**

Use the change set from Step 1.5. For each file:

| Diff status | What to do |
|---|---|
| `unchanged` | Trust the existing index mapping — no re-scan needed |
| `new` | Read the file. Find which category (or categories) its content belongs to. Update the map. |
| `changed` | Read the file. Re-verify its category mapping. Update the map entry. |
| `deleted` | Remove from the Semantic Map. If it was the only file for a category, mark that category for generation. |
| `stub` | Default file exists but has no real content — check 2c to decide whether to migrate from another doc file or generate from source code. |

Do not assume filenames map to categories. A file named `tech-spec.md` may cover system architecture. A file named `notes.md` may cover multiple categories. `architecture.md` may be a renamed `system.md`. Read to understand content, not to match names.

**Only files read in 2b (i.e., `new` and `changed`) are candidates for semantic remapping.** Unchanged files are not re-read for mapping — their existing index entry stands.

**2c — Decide the action for each category**

For each category, choose one action using this decision tree:

1. **Does a non-stub doc file already cover this category?** (confirmed by the diff, or found in 2b)
   - If that file is the expected `<category>.md` → `update` (add/adjust what changed)
   - If it's a differently-named file (e.g., `tech-spec.md` covers system) → `migrate` (update the index to point there; only write if content is actually missing)

2. **Is `<category>.md` a stub AND no other doc file covers it?**
   - Check source code files (models, routes, config) for content to draw from
   - If source code exists → `generate` (write from scratch using source code, not existing docs)
   - If nothing exists → `generate` with a note that coverage is thin

3. **Nothing changed for this category?** → `skip`

**Never `generate` when doc content already exists in another file.** Generating destroys the user's existing writing. Prefer `migrate` or `update` whenever any doc file covers the category, even partially.

Result: `category → actual file(s) → action`

Actions:
- `update` — doc file exists with real content, add or adjust only what changed
- `migrate` — content lives in a differently-named file; update the index mapping, write only what's missing
- `generate` — no doc file covers this category at all; write from scratch using source code
- `skip` — unchanged, nothing to do

**2d — Resolve duplication**

If any content appears in multiple files, choose one home. The other file gets a short reference ("See system.md → Components"), not a copy.

**2e — Extract the user's writing style (conditional)**

Only run if:
- It is the first sync with real content (no prior style observed), OR
- More than 20% of non-stub files are `new` or `changed` in the diff

If triggered, use only the files already read in 2b — no extra reads. Observe:

- **Headings** — formal ("API Contracts") or conversational ("What is this", "How to Run")? Flat or nested?
- **Diagrams** — unicode box art (`┌──┐`)? Simple arrows (`A → B`)? Numbered flow?
- **Prose density** — full explanatory sentences, or terse one-liners?
- **Procedures** — numbered steps or bullets? Code blocks for commands?
- **Tables** — when used vs lists? Column naming style?
- **Section naming** — by topic ("Call Status Lifecycle") or by type ("Reference")?

If not triggered, fall back to `## Documentation Style` in document.md.

Priority for writing:

1. **User's observed style from existing docs** (when extracted above) — always wins
2. **`## Documentation Style` in document.md** — used otherwise
3. **SKILL.md writing style defaults** — last resort only

Also read `docs_folder/<repo-name>.md` (TOC) to understand the current structure.

**The index is now ground truth.** The verified map from this step drives all writing in Steps 3–5. Do not re-scan files or second-guess the map in later steps.

### Step 3 — Gather repo context

Run: `git log --oneline -20` and `git diff HEAD~5 HEAD --stat`

Read key source files to understand the current state of the system (models, API routes, config — guided by the Documentation Rules). Focus on files relevant to the categories being updated or generated.

### Step 4 — Show scan report and confirm

Present the scan findings before writing anything. Show:

```
Scan complete — docs_folder: <path>

Files:
  <existing-file>.md    237 lines  changed (+45)
  <other-file>.md        89 lines  new
  data.md                 6 lines  stub
  api.md                  6 lines  stub
  features/                         unchanged

Semantic mapping:
  system    → <existing-file>.md   (Components, stack, lifecycle)
  data      → data.md              (stub — will generate)
  api       → api.md               (stub — will generate)
  decisions → <other-file>.md      (partial — will consolidate to decisions.md)
  issues    → issues.md            (stub — will generate)

Style: conversational headings, unicode box diagrams, numbered steps (from <existing-file>.md)

Plan:
  Update  : <existing-file>.md (system — add recent decisions)
  Generate: data.md, api.md, issues.md
  Migrate : decisions from <other-file>.md → decisions.md
```

Ask: "Ready to update? (yes / no)"

If no: stop. Do not write anything.

### Step 5 — Write category files

For each category, update `docs_folder/<category>.md` following Documentation Style, Rules, and Exclusions:
- Preserve all existing content that is still accurate
- Add or update content based on what changed
- If migrating from a legacy single file, distribute content into the correct category file and note the migration
- Each file must end with `[← Back to index](<repo-name>.md)` where repo-name is the current directory name
- Do not delete content unless it is clearly obsolete or moved

### Step 6 — Write back the full index

Rewrite `## Documentation Index` in `document.md`. Both sections must be updated.

**### Structure**
Replace with the output from a fresh run of `compute-stats.sh` — the new snapshot after writing.
Format each row:
```
| file | lines | last_modified | change_since_last_sync |
```
`change_since_last_sync` should show what changed: `— ` (first run), `+N lines`, `-N lines`, `new`, `unchanged`.

**### Semantic Map**
Rewrite to reflect the verified mapping from Step 2c. For every category:
- **File(s)** — actual file(s) where this category's content lives. Comma-separated if multiple. Corrected if the user renamed or moved a file.
- **Topics** — comma-separated list of the main headings now in the file. Under 60 chars. Updated for files that were written or re-scanned; kept from previous for unchanged files.
- **Last synced** — today's date (YYYY-MM-DD) for files written; unchanged for files only read.

Do not silently discard corrections. If `system → system.md` was in the old index but content actually lives in `tech-spec.md`, write `system → tech-spec.md`.

Also update `docs_folder/<repo-name>.md` (TOC) if any file mappings changed.

### Step 7 — Sync to remote (if configured)

If `docs_repo` is set in document.md, run sync-remote for each updated file:
`bash <skill-dir>/scripts/sync-remote.sh "<docs_folder>/<category>.md" "<docs_repo>"`

### Step 8 — Confirm

Tell the user which files were updated and their paths.

---

## Notes

- Never invent content not in the commits, source files, or this session's context.
- Follow the Documentation Rules in document.md precisely — they override your defaults.
- Consistency with existing docs in the folder is a priority. Match what's already there.
- Always confirm with the user before writing. Never write silently.

## Writing style

These are defaults — applied only when there are no existing docs to learn style from.
If existing docs exist, Step 2d takes precedence. Never impose these defaults over the user's observed style.

- **Short bullets over paragraphs.** One idea per line. No walls of text.
- **Plain English.** If a non-technical teammate couldn't follow it, simplify.
- **Tables for structured data.** Fields, endpoints, dependencies — always a table.
- **Simple flow diagrams when useful.** Use `A → B → C` inline or a fenced code block. Only use full UML when a flow genuinely cannot be expressed more simply.
- **No jargon without explanation.** If you must use a term, define it on first use in plain language.
- **Decisions in one line.** "Chose X over Y — reason." Not a paragraph.

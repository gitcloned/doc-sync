# Testing Strategy — doc-sync skill

A skill is not a classic app. There's no server to hit, no UI to click, no API to call.
The components are: shell scripts, a SKILL.md instruction file, and AI-generated output.
Each needs a different testing approach.

---

## What we're testing

| Component | What can go wrong |
|---|---|
| Install script | Wrong paths, missing git check, hook not written, document.md malformed |
| Git hook | Not executable, wrong branch filter, fails silently, doesn't invoke AI |
| SKILL.md instructions | AI misunderstands, skips steps, hallucinates sections, ignores document.md rules |
| Doc output | Wrong location, missing sections, stale content, overwrites instead of updates |
| Docs repo sync | Wrong remote, commit fails, merge conflict not handled |

---

## Layer 1 — Shell script tests (deterministic, automated)

These test the install script and git hook independently of any AI.

**Tool:** `bats` (Bash Automated Testing System) — `brew install bats-core`

**What to test:**

```
tests/
├── test_install.bats
│   ├── creates document.md in repo root
│   ├── document.md contains correct config values
│   ├── .git/hooks/post-push is created
│   ├── .git/hooks/post-push is executable
│   ├── aborts if not a git repo
│   └── skips docs-repo question if user leaves blank
│
└── test_hook.bats
    ├── hook fires on push to configured branch
    ├── hook does NOT fire on non-configured branch
    └── hook exits cleanly if AI invocation fails (no crash)
```

**How to run:**
```bash
bats tests/
```

**Setup:** Each test creates a temp git repo (`mktemp -d`), runs install into it, and asserts filesystem state. Torn down after each test.

---

## Layer 2 — Document.md parsing tests (deterministic, automated)

The sync script reads `document.md` to extract config (folder path, branches, rules).
This parsing must be tested independently of the AI.

```
tests/
└── test_parse_document.bats
    ├── reads docs_folder correctly
    ├── reads sync_branches as array
    ├── reads docs_repo (optional, absent = skip)
    ├── extracts Documentation Rules section as text block
    └── handles missing optional fields without error
```

Use fixture `document.md` files in `tests/fixtures/` for different scenarios
(minimal config, full config, missing optional fields, custom rules).

---

## Layer 3 — AI output tests (non-deterministic, smoke + structural)

You cannot assert exact AI output. You assert structure and presence.

**Approach: fixture-based smoke tests**

1. Create a test git repo with known commits (scripted, reproducible)
2. Run `/doc-sync` against it
3. Assert the output doc:
   - File exists at the correct path
   - Contains required sections (based on document.md rules)
   - Is not empty
   - Does not contain placeholder text like "TODO" or "..."

```
tests/fixtures/
├── sample-repo/          ← a real git repo with scripted commits
│   ├── setup.sh          ← creates commits: "add auth", "add data model", "fix bug"
│   └── document.md       ← rules: document auth decisions, data model, API changes
│
└── expected-sections.txt ← list of headings that MUST appear in output
    # Architecture
    # Data Model
    # Recent Changes
```

**Run:**
```bash
tests/run_ai_smoke.sh
# → sets up fixture repo
# → runs doc-sync
# → checks output for required sections
# → prints PASS / FAIL per check
```

**Important:** AI smoke tests are slow and cost tokens. Run manually, not in CI.

---

## Layer 4 — Manual golden file review (human judgment)

Some quality checks can't be automated — only a human can judge:

- Are the docs actually useful and readable?
- Does the AI respect the documentation rules in `document.md`?
- Does incremental sync add new content without destroying old content?
- Does `/doc-sync full` regenerate cleanly?

**Process:**
1. Run against a real project (this repo is a good candidate)
2. Read the output doc
3. Edit `document.md` rules if output is off
4. Re-run and compare

Keep a `tests/golden/` folder with reference outputs for known fixture repos.
On major skill changes, diff new output against golden files to catch regressions.

---

## Layer 5 — Cross-harness compatibility check (manual, pre-publish)

Before publishing to agentskills.io, verify the skill works on at least one other harness.

**Checklist:**
- [ ] Install flow works on Codex CLI (no Claude-specific paths assumed)
- [ ] Git hook invokes the correct AI binary for the harness
- [ ] SKILL.md instructions are followed correctly (not Claude-specific phrasing)
- [ ] No hardcoded `~/.claude/` paths in scripts

---

## Test execution summary

| Layer | When to run | How |
|---|---|---|
| Shell script tests | Every change to scripts | `bats tests/` (fast, ~seconds) |
| Parsing tests | Every change to parse logic | `bats tests/` |
| AI smoke tests | Before a release | `bash tests/run_ai_smoke.sh` (slow) |
| Golden file review | On major output changes | Manual diff |
| Cross-harness check | Before publishing to agentskills.io | Manual |

---

## Test fixtures needed (build these first)

- [ ] `tests/fixtures/sample-repo/setup.sh` — creates a scripted git repo with realistic commits
- [ ] `tests/fixtures/document.md` — minimal and full variants
- [ ] `tests/fixtures/expected-sections.txt` — required headings in output
- [ ] `tests/golden/sample-repo-output.md` — reference output for the fixture repo

# /project-status — Read-Only Project Dashboard

## Purpose

Display a concise, read-only snapshot of the project's current state: ideas, feature progress, and audit freshness. No prompts, no actions, no "would you like to..."

## Behavior

This command is purely informational. It reads existing state and presents it. It never runs audits, modifies files, or offers next steps.

## Sections

### 0. Clean Slate Check

If all of the following are true, print `**No active ideas, features, or incomplete work.**` in place of the Ideas and Features sections:
- No `.project/ideas/*.md` files exist (or directory missing)
- No `.project/features/*/status` files exist (or directory missing), OR all features have status `complete`

### 1. Ideas

Count `.project/ideas/*.md` files. Omit this section if the directory doesn't exist or is empty (the clean slate message covers it).

### 2. Features

Omit this section if `.project/features/` doesn't exist or contains no feature directories (the clean slate message covers it). Also omit if all features are `complete` — they're covered by the clean slate message.

Read `.project/features/*/status` for each feature directory:

- Show the feature slug and its status (`discovered` | `planned` | `in_progress` | `complete`)
- If `todo.md` exists in the feature directory: count checked (`- [x]`) and total (`- [`) items, and show the text of the first unchecked item
- Features at `discovered` or `planned` may not have `todo.md` — show status only

### 3. Audits

For each of the five audit types (code-review, security, observability, logging-coverage, upgrade):

**Find the latest audit plan:**
- **Primary:** Look in `.project/audits/` for the matching file (`code-review.md`, `security.md`, `observability.md`, `logging-coverage.md`, `upgrade.md`)
- **Legacy fallback:** If not found in `.project/audits/`, check `.project/reviews/` for old-format files (`*-review.md`, `*-security-audit.md`, `*-observability-audit.md`, `*-logging-coverage-audit.md`)

**Determine freshness:**
1. Extract the `**Commit:**` SHA from the file header
2. If no `**Commit:**` field exists, treat the audit as "stale (no commit stamp)"
3. Run `git diff --name-only <audit-sha> HEAD` — if the diff is empty or all changed files start with `.project/`, the audit is **current**; otherwise it is **stale**
4. Count the number of commits between the audit SHA and HEAD: `git rev-list --count <audit-sha>..HEAD`
5. Also check `git status --porcelain` — if any non-`.project/` files have uncommitted changes, ALL audits are **stale**

**Extract verdict:**
- Code review: `**Assessment:**` value (Grade A-F)
- Security audit: `**Assessment:**` value
- Observability audit: `**Assessment:**` value
- Logging coverage audit: `**Assessment:**` value
- Upgrade audit: `**Assessment:**` value

**Display format per audit:**
- Current: `current (<sha>) <Verdict-field>: <value>`
- Stale with SHA: `stale — N commits behind — <Verdict-field>: <value>`
- Stale without SHA: `stale (no commit stamp) — <Verdict-field>: <value> — <report-date>`
- Never run: `never run`

## Output Format

Print directly to the conversation (no file created):

```
## Project Status

**Ideas:** N captured

**Features:**
  feature-slug: in_progress — next: "First unchecked item text" (4/7)
  other-feature: planned

**Audits:**
  code-review: current (b3e0aa0) Grade: B
  security: stale — 2 commits behind — Needs Improvement
  observability: never run
  logging: stale (no commit stamp) — Good — 2026-03-15
  upgrade: current (b3e0aa0) Current
```

## Constraints

- **Read-only** — never modify any files
- **No prompts** — never ask "would you like to run X?"
- **No suggestions** — don't recommend next steps or actions
- **Silent on missing** — if `.project/` doesn't exist, say "No project state found" and stop
- **Fast** — minimize git operations; one `git status --porcelain` check covers the dirty-tree case for all audits

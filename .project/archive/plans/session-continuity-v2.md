# Plan: Session Continuity v2

**Status:** completed
**Origin:** PAO project session 2026-02-15 — requirements derived from real-world usage

---

## Problem Statement

The current session continuity system (`/checkpoint` + `/startup`) has several issues discovered through heavy use on the PAO project:

### 1. Context is lost between sessions
When a session ends, the full conversation context (corrections, reasoning, exact decisions) is gone. The session summary (200-400 words) captures *what* happened but not *why* or *how*. When the next session needs a specific detail — "what did we decide about extra_hosts?" — it has to guess or ask the user to repeat themselves.

### 2. `session.yaml` is redundant
`session.yaml` duplicates information from the session summary in a less readable format. The `/startup` command reads `last_topic`, `blockers`, `next` — all of which already exist in the session summary's sections. The structured YAML only helps if something is parsing it programmatically, and nothing is — Claude reads it either way and can read markdown just as well.

### 3. `project.yaml` deployment section is dead weight
The deployment config in `project.yaml` was designed for `bin/dev deploy <env>`, but projects with any complexity outgrow it and use custom `deploy.sh` scripts. PAO's `project.yaml` has stale/wrong deployment values (wrong port, wrong hostname format). The identity fields (`name`, `type`, `created`) have some value but are also in memory files.

### 4. The checkpoint hook has drifted from the command spec
The hook (`checkpoint.sh`) validates sections and fields that no longer exist in the current checkpoint command spec:
- Hook checks for `session-checkpoint.md` with sections like "The Story So Far" — the command spec produces session archives in `sessions/YYYY-MM-DD_HHMMSS.md` with "Changed/Decided/Next" sections
- Hook checks for `decisions:` field in `session.yaml` — the command spec explicitly removed this field
- Hook archives to `.project/checkpoints/` — the command spec archives to `.project/sessions/`

### 5. `.project/` folder structure is bloated
Active state files are mixed with accumulating archives. As session archives grow (and context tapes will make this faster), the top-level `.project/` becomes cluttered.

---

## Scope

Ship: A (context tapes), B (kill session.yaml), C (slim project.yaml), D (startup awareness), F (reorg), G (hook fix).
Defer: `/review-history` command — no consumer until tapes exist and the distillation shape is clear.

---

## Changes

### A. Add context tapes to `/checkpoint`

**New step** between "Write Slim Session Archive" and the completion banner:

1. Write conversation context to `.project/archive/contexts/YYYY-MM-DD_HHMMSS.md`
2. This is the "tape" — a record of what was said, what decisions were made, and what corrections the user provided
3. It is NEVER loaded into context automatically — it's searchable reference material

**Format rules:**
- **Include:** user messages and Claude's prose responses only
- **Exclude:** all tool calls, tool output, and system messages — cut entirely
- **No line cap** — cutting tool content is the size control; the remaining dialogue is naturally compact
- What Claude says *before* a tool call gives the intent; what Claude says *after* gives the result. The tool invocation itself is noise in hindsight.
- Chronological order, clear `USER:` / `CLAUDE:` delineation
- Horizontal rules (`---`) between exchanges for readability

**Session summary** (existing, slim) goes to `.project/archive/sessions/YYYY-MM-DD_HHMMSS.md`

Both files share the same timestamp so they're paired.

### B. Kill `session.yaml`

Remove `session.yaml` entirely. Its responsibilities are absorbed:

| session.yaml field | New home |
|---|---|
| `last_topic` | Session summary — implicit from content |
| `mode` | Not needed — always `idle` at checkpoint |
| `focus.task`, `focus.plan_ref`, `focus.files` | Not needed — `status.md` tracks active work |
| `blockers[]` | Session summary — "Blockers" section (add if not present) |
| `next[]` | Session summary — "Next" section (already exists) |
| `last_updated` | File timestamp on latest session summary |
| `update_source` | Not needed |

**Impact:**
- `/checkpoint` stops writing `session.yaml`
- `/startup` reads latest session summary instead of `session.yaml`
- `checkpoint.sh` hook stops validating `session.yaml`
- Schema template `standards/schemas/session.yaml` deleted
- `.gitignore` entry removed

### C. Slim down `project.yaml`

Keep only identity fields:

```yaml
schema_version: "2.0"
name: "pao"
type: web-service
created: "2026-02-04"
```

Remove the entire `deployment:` section. Projects that use `bin/dev deploy` can keep it, but the schema should not require it.

**Impact:**
- `bin/dev deploy` checks for `deployment:` section and errors gracefully if missing ("No deployment config — use a custom deploy.sh")
- Schema template updated to 2.0 with deployment optional
- `standards/docker.md` updated to note that custom `deploy.sh` is the preferred pattern for complex deployments

### D. Update `/startup` to know about context tapes

Add one line to the Phase 3 output when tapes exist:

```
**History:** N session tapes in .project/archive/contexts/ — searchable for specific details
```

Update Phase 1: if the user asks about something specific from a previous session, search context tapes via grep before asking the user to repeat themselves.

Kill `latest-summary.md` pointer — filenames are `YYYY-MM-DD_HHMMSS.md` and sort naturally. `/startup` just reads the last file in `archive/sessions/` sorted by name.

### E. ~~Add `/review-history` command~~ — DEFERRED TO v3

Ship the data source (context tapes) first, accumulate enough tapes to understand what distillation looks like in practice, then build the analyzer.

### F. Reorganize `.project/` directory

```
.project/
├── project.yaml              # project identity (slim)
├── status.md                 # current work in progress
├── backlog.md                # remaining work queue
├── plans/                    # active plans only
├── archive/                  # everything historical
│   ├── sessions/             # slim session summaries
│   ├── contexts/             # full context tapes
│   ├── plans/                # completed plans
│   ├── discoveries/          # archived discoveries
│   ├── reviews/              # code review reports
│   ├── audits/               # audit reports
│   └── ideas/                # captured ideas
```

**What moved:**
- `sessions/` → `archive/sessions/`
- `discoveries/` → `archive/discoveries/`
- `reviews/` → `archive/reviews/`
- `plans/archive/` → `archive/plans/`
- `audits/` → `archive/audits/`
- `ideas/` → `archive/ideas/`

**What's removed:**
- `latest-summary.md` — killed, startup sorts by filename
- `session.yaml` — killed (change B)
- `dev_standards/` — not part of canonical structure (existing dirs can stay, but not in the template)

**Migration:** manual per-project. Not worth automating via `update-schema` for a one-time operation across a handful of projects.

### G. Fix checkpoint hook

Rewrite `checkpoint.sh` to match the actual command spec:
- Validate session summary exists in `archive/sessions/` (not `session-checkpoint.md`)
- Validate context tape exists in `archive/contexts/` with matching timestamp
- Drop `session.yaml` validation entirely
- Drop `decisions:` field check
- Validate session summary has required sections: "Changed", "Next" (minimum)
- Update metrics to reflect new structure

---

## Files to Modify

### Dev Toolkit
| File | Change |
|---|---|
| `standards/commands/pointers/checkpoint.md` | Add context tape step, remove session.yaml step, remove latest-summary.md step, update paths to archive/ |
| `standards/commands/pointers/startup.md` | Read latest from archive/sessions/ instead of session.yaml, add context tape awareness, remove latest-summary.md reference |
| `.claude/hooks/checkpoint.sh` | Rewrite to match new spec |
| `standards/schemas/project.yaml` | Remove deployment section requirement, bump to 2.0 |
| `standards/schemas/session.yaml` | **Delete** |
| `bin/dev` | Make deployment section optional in deploy command, remove session.yaml from init |
| `standards/docker.md` | Note custom deploy.sh as preferred for complex deployments |
| `templates/seed/CLAUDE.md` | Update .project/ structure description |
| `templates/seed/.gitignore` | Remove session.yaml entry, add archive/ patterns |
| `standards/project-structure.yaml` | Update to reflect new layout |

### Per-Project Migration (manual, after toolkit update)
1. `mkdir -p .project/archive/{sessions,contexts,plans,discoveries,reviews,audits,ideas}`
2. `mv .project/sessions/*.md .project/archive/sessions/` (except .gitkeep)
3. `mv .project/discoveries/*.md .project/archive/discoveries/`
4. `mv .project/reviews/*.md .project/archive/reviews/`
5. `mv .project/plans/archive/*.md .project/archive/plans/`
6. `mv .project/audits/*.md .project/archive/audits/`
7. `mv .project/ideas/*.md .project/archive/ideas/`
8. `rm .project/session.yaml .project/sessions/latest-summary.md`
9. Remove empty old directories
10. Slim `project.yaml` to identity fields only

---

## Design Principles

1. **Small context, deep reference** — startup loads minimal state; context tapes are searchable but never auto-loaded
2. **One source of truth** — no more session.yaml duplicating session summaries
3. **Active state at top, archives nested** — `.project/` top level is what you're working on now
4. **Context tapes are write-once** — never edited after creation, always searchable
5. **Tool content is noise in hindsight** — tapes capture dialogue only; Claude's prose before/after tools carries the intent and result

---

## Resolved Questions

1. **Context tape size** — No line cap. Excluding all tool calls/output is the size control. Remaining dialogue is naturally compact.
2. **Migration path** — Manual per-project. Not worth automating for a one-time operation.
3. **`latest-summary.md` pointer** — Killed. Filenames sort naturally by date.
4. **Memory file budget** — Keep the 400-line cap. Context tapes are reference, not fast-loading essentials. Separate concerns.
5. **`dev_standards/`** — Not part of canonical structure. Existing dirs can stay but not in the template.
6. **`/review-history`** — Deferred to v3. Ship the data source first.

# Slash Commands Reference

Slash commands available in dev-toolkit projects.

---

## Core Workflow Commands

### `/startup`

**Purpose:** Session initialization and context loading

**Usage:**
```bash
/startup
```

**What it does:**
- Loads current session state from `.project/session.yaml`
- Displays current task, blockers, and next steps
- Provides context for resuming work

**When to use:** Start of every Claude Code session

---

### `/planning`

**Purpose:** Create implementation plans for new features or tasks

**Usage:**
```bash
/planning
```

**What it does:**
- Guides discovery process (requirements gathering)
- Creates detailed implementation plan
- Saves plan to `.project/plans/YYYY-MM-DD-<task>.md`
- Updates project metadata if needed

**When to use:** Before starting any new feature or major task

**Output:** Plan file with:
- Requirements summary
- Implementation steps
- Files to modify/create
- Testing strategy
- Success criteria

---

### `/implement`

**Purpose:** Execute tasks from implementation plan

**Usage:**
```bash
/implement
```

**What it does:**
- Reads current plan from `.project/session.yaml`
- Executes implementation steps
- Updates task status in real-time
- Creates checkpoints as work progresses

**When to use:** After `/planning` creates a plan

---

### `/checkpoint`

**Purpose:** Save session progress for continuity

**Usage:**
```bash
/checkpoint
```

**What it does:**
- Captures current session state
- Documents completed work, blockers, decisions
- Saves to `.project/sessions/YYYY-MM-DDTHHMM-handoff.md`
- Updates `.project/session.yaml`

**When to use:**
- End of work session
- Before switching tasks
- After completing major milestone
- When blocked and stepping away

**Output:** Handoff document with:
- What was accomplished
- Current blockers
- Decisions made
- Next steps
- Session context for resumption

---

### `/backlog`

**Purpose:** Manage implementation backlog - fetch next block or check status

**Usage:**
```bash
/backlog              # Fetch next block (default)
/backlog status       # Show status summary
```

**What it does:**
- **Fetch mode (default):** Pulls next task block from `.project/backlog.md` into `.project/status.md` with time tracking
- **Status mode:** Shows completion percentage and next tasks

**When to use:**
- After completing a block of work, fetch the next block
- Check overall backlog progress with `status`

---

### `/discovery`

**Purpose:** Deep exploration and requirements gathering

**Usage:**
```bash
/discovery
```

**What it does:**
- Comprehensive codebase exploration
- Stakeholder requirement gathering
- Technical constraint identification
- Creates `.project/discovery.md`

**When to use:**
- New project kickoff
- Major feature planning
- Before architectural decisions

**Output:** Discovery document with:
- Project context and goals
- Technical requirements
- Constraints and dependencies
- Success criteria
- Architecture decisions

---

## Quality Assurance Commands

### `/code-review`

**Purpose:** Comprehensive code review against discovery document and best practices

**Usage:**
```bash
/code-review
```

**What it does:**
- Reads discovery document (`.project/discovery.md`)
- Runs automated tools (linting, type checking, security scans, test coverage)
- Works through systematic checklist (`.claude/templates/review-checklist.md`)
- Documents findings by severity (CRITICAL/HIGH/MEDIUM/LOW)
- Creates prioritized recommendations

**When to use:**
- Before production deployment
- After completing major feature
- During code quality audits
- When preparing for handoff

**Output:** `.project/reviews/YYYY-MM-DD-review.md` with:
- Executive summary (grade, discovery alignment, major concerns)
- Automated tool results
- Findings organized by severity
- Specific, actionable fixes with code examples
- Prioritized recommendations (immediate/short-term/optional)
- Final verdict (ship-it decision)

**Review categories:**
1. Discovery alignment
2. Architecture & design
3. Code quality
4. Error handling & edge cases
5. Testing
6. Performance & scalability
7. Security
8. Documentation
9. Maintenance & operations
10. Standards compliance

---

### `/generate-onboarding`

**Purpose:** Create comprehensive project context document for Claude sessions

**Usage:**
```bash
/generate-onboarding
```

**What it does:**
- Analyzes complete project structure and codebase
- Extracts database schemas from migrations/models
- Documents all API endpoints from route definitions
- Captures architecture decisions from discovery documents
- Maps directory structure and key files
- Documents environment configuration
- Creates dense, information-rich reference document

**When to use:**
- After initial discovery and planning (project structure established)
- After database schema changes
- After significant architectural changes
- Before long gaps in development
- When onboarding document is outdated

**Output:** `.project/CLAUDE_START_HERE.md` with:
- Project overview and goals
- Technical architecture and tech stack rationale
- Complete database schema (tables, indexes, relations)
- API endpoint reference (all routes, request/response schemas)
- Directory structure breakdown
- Configuration and environment variables
- Development workflow (run, test, build, deploy)
- Implementation status (complete/in-progress/planned)
- Key design decisions and trade-offs
- Quick reference for common tasks

**Document format:**
- Optimized for Claude consumption (not human readability)
- Dense, code-heavy examples
- Complete schemas, not summaries
- Cross-references to actual files
- Assumes reader has filesystem access

**Benefits:**
- New Claude sessions get complete context in <5 minutes
- No need to read migrations to understand schema
- No need to read route files to know API
- Immediate understanding of design decisions
- Can resume work without exploration phase

---

## Maintenance Commands

### `/audit-toolkit`

**Purpose:** Analyze drift between current project and dev-toolkit standards

**Usage:**
```bash
/audit-toolkit
```

**What it does:**

**For dev-toolkit managed projects:**
- Reads `standards/project-structure.yaml` for authoritative expectations
- Checks directory structure against schema
- Classifies command files as CURRENT/POINTER/OUTDATED/CUSTOM/MISSING
- Reports diffs for custom-modified files
- Verifies schema version
- Saves report to `.project/toolkit-audit.md`

**For legacy/manual projects (no .project/project.yaml):**
- Scans for existing markdown documents
- Uses subprocess to classify each as DISCOVERY/PLAN/HYBRID/OTHER
- Reports migration suggestions with confidence levels
- Provides path to adopt dev-toolkit structure

**When to use:**
- Before running `/migrate-toolkit`
- Periodically to check for drift
- After toolkit updates
- When onboarding a legacy project to dev-toolkit

**Output:** `.project/toolkit-audit.md` with:
- Command status (CURRENT/POINTER/OUTDATED/CUSTOM/MISSING)
- Structural issues (missing/deprecated directories)
- Schema version status
- Summary and recommended next steps

**Command classifications:**
- CURRENT: Full copy matching standards (up to date)
- POINTER: Deprecated pointer file (should convert to full copy)
- OUTDATED: Older version of standards file
- CUSTOM: User modified (review needed)
- MISSING: Command not in project (needs copy from standards)

**Important:** This is a read-only operation - makes no changes to files.

---

### `/migrate-toolkit`

**Purpose:** Interactively update project to match current dev-toolkit standards

**Usage:**
```bash
/migrate-toolkit
```

**Requirements:**
- Must run `/audit-toolkit` first
- Audit report must be <1 hour old (warns if stale)

**What it does:**

**Standard Migration (dev-toolkit projects):**
- Creates missing directories
- Copies missing commands from standards
- Converts deprecated pointer files to full copies
- Updates outdated command files
- Handles custom files with diff + user decision
- Removes deprecated directories
- Updates templates and schema

**Legacy Migration (non-dev-toolkit projects):**
- Phase 1: Creates full dev-toolkit structure + copies command files
- Phase 2: Moves classified documents to proper locations
- Phase 3: Reports what needs manual review

**When to use:**
- After `/audit-toolkit` identifies drift
- When updating to new toolkit standards
- When onboarding a legacy project to dev-toolkit

**Safety features:**
- Checks for uncommitted changes (warns if dirty)
- User approves every single change
- Can skip individual items
- Can abort mid-migration
- Git is the safety net (use `git diff` to review)

**Migration flow:**
```
1. Parse audit report (determines standard vs legacy flow)
2. Present complete migration plan
3. For each item:
   - Show context and options
   - User chooses: Apply/Skip/Show details/Abort
   - Execute if approved
4. Final summary (applied/skipped counts)
5. Option to delete audit report
```

**Output:** Updated project files + migration summary

**Important:**
- Fully interactive - no automatic changes
- Partial migrations are fine (can skip and re-run later)
- Idempotent (safe to run multiple times)
- Uses standalone copy model (not pointers) for stability

---

## Command Integration

**Typical workflow:**

```
/startup
    ↓
/discovery  (for new projects)
    ↓
/planning
    ↓
/implement
    ↓
/code-review  (quality check)
    ↓
/checkpoint  (save progress)
    ↓
/backlog  (next task)
```

---

## File Locations

**Commands:** `.claude/commands/*.md` (full copies from `standards/commands/`)

**Supporting files:**
- Discovery: `.project/discovery.md` (active) or `.project/discoveries/` (archived)
- Plans: `.project/plans/`
- Sessions: `.project/sessions/`
- Reviews: `.project/reviews/`
- Status: `.project/status.md`
- Backlog: `.project/backlog.md`
- Project config: `.project/project.yaml`
- Review checklist: `.claude/templates/review-checklist.md`

---

## Notes

- All slash commands are defined in `standards/commands/`
- Projects get full copies of command files during `dev init`
- This ensures projects don't break when standards evolve
- Updates are opt-in via `/migrate-toolkit`
- Commands are project-agnostic and work across all project types

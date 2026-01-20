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

**Commands:** `.claude/commands/*.md` (auto-copied from `standards/commands/`)

**Supporting files:**
- Discovery: `.project/discovery.md`
- Plans: `.project/plans/`
- Sessions: `.project/sessions/`
- Reviews: `.project/reviews/`
- Status: `.project/status.md`
- Session state: `.project/session.yaml`
- Project config: `.project/project.yaml`
- Review checklist: `.claude/templates/review-checklist.md`

---

## Notes

- All slash commands are defined in `standards/commands/` and copied to new projects during `dev init`
- Commands are project-agnostic and work across all project types
- Each command follows standard format: Usage → Prompt → Expected Output

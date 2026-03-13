# Discovery Command

**Purpose:** Freeform conversation to explore what you're building and capture requirements.

---

## Phase 0: Write Context Tape (FIRST — before any other action)

Silently write current conversation context to `.project/archive/contexts/YYYY-MM-DD_HHMMSS.md`.

- **Unconditional and silent** — no user-facing output, no LLM synthesis
- Create `.project/archive/contexts/` if it doesn't exist
- **Format:** Same as checkpoint context tapes — user/Claude dialogue only, no tool calls
  - Chronological order, `USER:` / `CLAUDE:` delineation, `---` between exchanges
  - If no prior conversation exists (fresh session), create the file with just the timestamp header and a note: `(Discovery started from fresh session)`

This is a safety net. If discovery is interrupted, context is not lost.

---

## Before Starting

**Check discovery status:**

1. If `.project/features/` exists, scan for any `status` file containing `discovered`:
   - If found: ERROR — Active discovery in progress for feature `<slug>`
   - Options: Enter plan mode to create a plan from it, OR delete the feature dir and start fresh
   - STOP — do not proceed
   - Note: Features at other statuses (`planned`, `in_progress`, `complete`) do NOT block new discovery

2. **Fallback (old structure):** If `.project/features/` does not exist, check `.project/discovery.md`:
   - If exists: ERROR — Active discovery in progress (legacy format)
   - Options: Enter plan mode to create a plan from it, OR delete it and start fresh
   - STOP — do not proceed

3. Otherwise:
   - INFO: Starting new discovery session
   - Proceed with discovery

---

## Command Flow

This is a conversational process, not a rigid checklist. Let the user tell their story.

### 1. Listen First

Let the user describe their idea in their own words. Don't interrupt with questions immediately - let them finish their thought.

### 2. Ask Open-Ended Questions

Use questions that encourage storytelling and exploration:

- "Tell me more about..."
- "What problem does this solve?"
- "Who will use this?"
- "What does success look like?"
- "Walk me through how someone would use this..."
- "What inspired this idea?"

### 3. Clarify Gradually

As the conversation develops, start asking more specific questions:

- **Scope:** "Is this for personal use, a team, or public?"
- **Scale:** "How many users/requests/items?"
- **Technology:** "Any specific tech you want to use? Any you want to avoid?"
- **Timeline:** "When do you want this working?"
- **Constraints:** "Any limitations I should know about?"
- **Production:** "Will this need a production deployment?" (if yes, ask if machine_11 or machine_12)

**Defaults to assume (unless user specifies otherwise):**
- **Language:** Python
- **Deployment:** Docker container
- **Port:** Dynamically allocated by dev-toolkit (don't ask about ports)
- **Traefik hostname:** `<project-name>-dev.local.fbnapps.com` for dev, `<project-name>.local.fbnapps.com` for prod
- **Dev environment:** Always machine_12 (don't ask)
- **Prod environment:** Ask if production is needed, and if so, which machine (11 or 12)

### 4. Identify Project Type

Based on the conversation, determine what type of project this is:

- **Web Service/API** - HTTP endpoints, REST/GraphQL, microservice
- **Web Application** - Frontend + backend, full-stack app
- **CLI Tool** - Command-line interface, developer tool
- **Library/Package** - Reusable code, npm/pip package
- **Desktop App** - Electron, native app
- **Background Service** - Cron job, worker, daemon
- **Data Pipeline** - ETL, processing, analytics

### 5. Present Summary for Approval

Before writing the discovery file, show the user a summary and ask for confirmation:

```
Here's what I captured:

Name: catfood-api
Type: web-service
Language: Python
Framework: Flask
Deployment: Docker container (port auto-allocated)
Traefik: catfood-api.local.fbnapps.com
Environment: Dev on machine_12, Prod on machine_11

Key Features:
- Single GET endpoint returning "catfood is yummy"
- Minimal test service

Does this look right? (yes to continue, or tell me what to change)
```

Wait for user approval before proceeding.

### 6. Capture the Discovery

After approval, create the feature bundle:

1. **Derive slug** from the project/feature name (kebab-case, e.g., `catfood-api`)
2. **Create directory:** `.project/features/<slug>/`
3. **Write `discovery.md`** inside the feature dir:

```markdown
# Project Discovery

**Date:** YYYY-MM-DD
**Status:** complete

## The Idea

[User's story in their own words - preserve the narrative]

## What We're Building

[Clear description of the project]

## Project Type

[web-service | web-app | cli-tool | library | desktop-app | background-service | data-pipeline]

## Key Requirements

- Requirement 1
- Requirement 2
- ...

## Users/Audience

[Who will use this and how]

## Success Criteria

[What does "done" look like?]

## Technical Preferences

- Language/Framework: [if specified]
- Deployment: [where will this run?]
- Constraints: [any limitations]

## Open Questions

- Question 1?
- Question 2?
- ...

## Next Steps

Plan mode will create implementation plan.
```

4. **Write `status`** file: plain text containing `discovered`

### 7. Update Project Metadata

Update `.project/project.yaml` with the discovered information:

```yaml
type: [discovered-type]  # was "pending"

deployment:
  protocol: http  # or grpc based on project type
  dev:
    machine: machine_12  # always dev environment
    port: null  # will be auto-allocated on first deploy
    traefik_hostname: <project-name>-dev.local.fbnapps.com
  prod:
    machine: <machine_11 or machine_12 or null if no prod>
    port: null  # will be auto-allocated on first deploy
    traefik_hostname: <project-name>.local.fbnapps.com  # or null if no prod
```

### 8. Enter Plan Mode

After writing `discovery.md`, `status`, and updating `project.yaml`:

1. Announce: "Discovery captured. Entering plan mode to create implementation plan..."
2. Call `EnterPlanMode`
3. Create plan in `.project/features/<slug>/plan.md`
   - Same format as existing plans: Goal, Context, Implementation Steps, Files to Change, Risks, Testing Plan
4. Create `todo.md` in `.project/features/<slug>/` with markdown checkboxes derived from plan steps
5. Present plan for approval via `ExitPlanMode`
6. On approval:
   - Update `status` to `planned`, then `in_progress` when building starts
   - Exit plan mode and begin building

---

## Guidelines

### Do:
- **Be conversational** - This is a dialogue, not an interrogation
- **Build on their ideas** - Expand and improve what they're describing
- **Capture excitement** - Preserve the "why" behind the idea
- **Ask "dumb" questions** - Better to clarify than assume
- **Suggest improvements** - But don't override their vision

### Don't:
- **Rush to technical details** - That's for the plan
- **Dismiss ideas** - Even if scope seems huge, capture it
- **Force a structure** - Let the conversation flow naturally
- **Skip to implementation** - This is exploration, not execution

---

## Completing Discovery

Discovery is complete when:
1. You understand what they want to build
2. You can identify the project type
3. You have enough context for planning
4. Open questions are captured for later

It's okay if details are fuzzy — the plan is for details.

Then:
1. Update `.project/project.yaml` with project type
2. Create `.project/features/<slug>/` with `discovery.md` and `status`
3. Enter plan mode to create `plan.md` and `todo.md` in the feature dir
4. On plan approval, update `status` and begin building

---

## Example Discovery Flow

**User:** "I want to build a thing that tracks my workouts"

**You:** "Tell me more about how you'd use this. Walk me through a typical day..."

**User:** [explains their workflow]

**You:** "Interesting! So you'd log workouts as you do them? Or after? Would you use this on your phone, computer, or both?"

**User:** [clarifies usage]

**You:** "Got it. What kind of data matters to you? Just exercises and reps, or also time, weight, how you felt?"

**User:** [details what they want to track]

**You:** "Nice. Is this just for you, or would you want to share with a trainer or friends?"

**User:** [describes audience]

**You:** "Perfect. This sounds like a web app - something you can access from phone and desktop. Should I capture this and move to planning?"

**User:** "Yes!"

**You:** *Creates `.project/features/workout-tracker/` with discovery.md + status, then enters plan mode*

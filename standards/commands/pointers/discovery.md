# Discovery Command

**Purpose:** Freeform conversation to explore what you're building and capture requirements. Discovery captures the *what* — planning (a separate step) figures out the *how*.

---

## Phase 0: Write Context Tape (FIRST — before any other action)

Silently write current conversation context to `.project/archive/contexts/YYYY-MM-DD_HHMMSS.md`.

- **Unconditional and silent** — no user-facing output, no LLM synthesis
- Create `.project/archive/contexts/` if it doesn't exist
- **Format:** Same as checkpoint context tapes — user/Claude dialogue only, no tool calls
  - Chronological order, `USER:` / `CLAUDE:` delineation, `---` between exchanges
  - If no prior conversation exists (fresh session), create the file with just the timestamp header and a note: `(Discovery started from fresh session)`

**Why this exists:** Claude's built-in plan mode clears context when it exits. The discovery conversation is rich and the discovery doc is only a summary. This tape preserves the full conversation so nothing is lost if context is cleared later.

---

## Before Starting

**Check discovery status:**

1. If `.project/features/` exists, scan for any `status` file containing `discovered`:
   - If found: ERROR — Active discovery in progress for feature `<slug>`
   - Options: Run `/planning` to create a plan from it, OR delete the feature dir and start fresh
   - STOP — do not proceed
   - Note: Features at other statuses (`planned`, `in_progress`, `complete`) do NOT block new discovery

2. **Fallback (old structure):** If `.project/features/` does not exist, check `.project/discovery.md`:
   - If exists: ERROR — Active discovery in progress (legacy format)
   - Options: Run `/planning` to create a plan from it, OR delete it and start fresh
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
- **Production:** "Will this need a production deployment?"

**Defaults to assume (unless user specifies otherwise):**
- **Language:** Python
- **Deployment:** Docker container on m13 (aiws)
- **Port:** Dynamically allocated by dev-toolkit (don't ask about ports)
- **Traefik hostname:** `<project-name>-dev.local.fbnapps.com` for dev, `<project-name>.local.fbnapps.com` for prod
- **Dev environment:** Always m13 (don't ask)
- **Prod environment:** Ask if production is needed; prod also runs on m13 unless GPU workloads require a different setup

**Standards note:** The project will need to comply with the observability standard (structured logging) and the deployment standard (deploy script). Don't belabor this during discovery — it's captured automatically during planning and code review. But if the user asks about logging, monitoring, or deployment, reference the standards.

### 4. Identify Project Type

Based on the conversation, determine what type of project this is:

- **Web Service/API** - HTTP endpoints, REST/GraphQL, microservice
- **Web Application** - Frontend + backend, full-stack app
- **CLI Tool** - Command-line interface, developer tool
- **Library/Package** - Reusable code, npm/pip package
- **Desktop App** - Electron, native app
- **Background Service** - Cron job, worker, daemon
- **Data Pipeline** - ETL, processing, analytics

### 5. Identify Observability Tier

Based on the project type and architecture:

- **Standard (structured logging only):** Standalone services, CLI tools, web apps, anything that doesn't exchange requests with other services as part of normal operation
- **Traced (logging + distributed tracing):** Services that are part of a multi-service request pipeline (e.g., PAO orchestrator, STT relay, HA command processor)

Default to standard. Only suggest traced if the project clearly participates in cross-service communication.

### 6. Present Summary for Approval

Before writing the discovery file, show the user a summary and ask for confirmation:

```
Here's what I captured:

Name: catfood-api
Type: web-service
Language: Python
Framework: Flask
Deployment: Docker container (port auto-allocated)
Traefik: catfood-api.local.fbnapps.com
Machine: m13
Observability: standard

Key Features:
- Single GET endpoint returning "catfood is yummy"
- Minimal test service

Does this look right? (yes to continue, or tell me what to change)
```

Wait for user approval before proceeding.

### 7. Capture the Discovery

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
- Observability: [standard or traced]
- Constraints: [any limitations]

## Open Questions

- Question 1?
- Question 2?
- ...

## Next Steps

Run /planning to create implementation plan.
```

4. **Write `status`** file: plain text containing `discovered`

### 8. Update Project Metadata

Update `.project/project.yaml` with the discovered information:

```yaml
type: [discovered-type]  # was "pending"

observability:
  tier: standard   # or traced

deployment:
  protocol: http  # or grpc based on project type
  dev:
    machine: m13
    port: null  # will be auto-allocated on first deploy
    traefik_hostname: <project-name>-dev.local.fbnapps.com
  prod:
    machine: <m13 or null if no prod>
    port: null  # will be auto-allocated on first deploy
    traefik_hostname: <project-name>.local.fbnapps.com  # or null if no prod
```

### 9. Recommend Next Step

After writing the discovery and updating project.yaml:

```
Discovery captured in .project/features/<slug>/discovery.md

Next: Run /planning when you're ready to create the implementation plan.
```

**Do not automatically enter plan mode.** The user may want to sit with the discovery, discuss it further, or come back to planning in a different session.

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
- **Auto-enter plan mode** - Discovery and planning are separate steps

---

## Completing Discovery

Discovery is complete when:
1. You understand what they want to build
2. You can identify the project type
3. You have enough context for planning
4. Open questions are captured for later

It's okay if details are fuzzy — the plan is for details.

Then:
1. Update `.project/project.yaml` with project type and observability tier
2. Create `.project/features/<slug>/` with `discovery.md` and `status`
3. Recommend `/planning` as the next step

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

**You:** "Perfect. This sounds like a web app - something you can access from phone and desktop. Should I capture this?"

**User:** "Yes!"

**You:** *Creates `.project/features/workout-tracker/` with discovery.md + status*
"Discovery captured. Run `/planning` when you're ready to create the implementation plan."

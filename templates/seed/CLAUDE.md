# {{PROJECT_NAME}}

**Project type not yet determined.** Run `/discovery` to explore what you're building.

## Available Commands

- `/startup` - Load context and resume work
- `/discovery` - Freeform conversation to explore your idea
- `/planning` - Create implementation plan from discovery
- `/continue-build` - Resume building after interruption
- `/checkpoint` - Archive conversation and create summary for continuity
- `/checkpoint-resume` - Finish an interrupted checkpoint from a fresh session
- `/code-review` - Comprehensive code review against discovery and standards
- `/security-audit` - Security audit with static analysis + Claude triage
- `/observability-audit` - Audit project observability against the standard
- `/logging-coverage-audit` - Qualitative audit of logging coverage and level discipline
- `/resolve-audits` - Consolidate remediation plans, execute fixes, archive
- `/idea` - Capture an idea with full context
- `/project-status` - Read-only project status dashboard
- `/frontend` - Enter frontend implementation mode (UX-first)
- `/upgrade-toolkit` - Update project to current dev-toolkit standards

## Workflow

1. `/discovery` - Explore what you're building
2. `/planning` - Create implementation plan (enters plan mode, writes plan + todo to disk)
3. Build - Plan mode exits and implementation starts automatically
4. `/continue-build` - Resume after interruption (next day, post-checkpoint)
5. `/checkpoint` - Archive the session when done
6. `/code-review` - Verify quality before shipping

## Shortcuts
- "ck ss" = check screenshot — read the latest file(s) from `/mnt/nas/Photos/Screenshots/`

## Project Files

- `.project/project.yaml` - Project metadata
- `.project/features/<slug>/` - Active feature bundles (discovery.md, plan.md, todo.md, status)
- `.project/ideas/` - Captured ideas (pre-discovery)
- `.project/audits/` - Current audit output (security, observability, logging-coverage, code-review, upgrade)
- `.project/plans/` - Legacy (no longer written to by audit commands)
- `.project/archive/` - Historical records (sessions, contexts, features, audits, discoveries, reviews, plans, ideas)

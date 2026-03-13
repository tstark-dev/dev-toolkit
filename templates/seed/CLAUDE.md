# {{PROJECT_NAME}}

**Project type not yet determined.** Run `/discovery` to explore what you're building.

## Available Commands
- `/startup` - Load context and resume work
- `/discovery` - Freeform conversation to explore your idea (creates plan automatically)
- `/checkpoint` - Archive conversation and create summary for continuity
- `/checkpoint-resume` - Finish an interrupted checkpoint from a fresh session
- `/code-review` - Comprehensive code review against discovery and best practices
- `/project-status` - Generate comprehensive project status report
- `/generate-docs` - Generate documentation (wiki, overview, codebase)
- `/ideas` - Capture, list, and promote ideas
- `/upgrade-toolkit` - Update project to current dev-toolkit standards

## Workflow
1. `/discovery` - Tell your story, explore the idea (plan is created automatically)
2. Build - Claude exits plan mode and implements directly
3. `/checkpoint` - Archive the session when done

## Shortcuts
- "ck ss" = check screenshot — read the latest file(s) from `/mnt/nas/Photos/Screenshots/`

## Project Files
- `.project/project.yaml` - Project identity metadata
- `.project/features/<slug>/` - Active feature bundles (discovery.md, plan.md, todo.md, status)
- `.project/plans/` - Legacy implementation plans
- `.project/archive/` - Historical records (sessions, contexts, features, discoveries, reviews, plans)

# Project Discovery

**Date:** 2026-03-11
**Status:** complete

## The Idea

Claude Code has gotten good enough that the old /planning and /backlog commands are dead weight. The real workflow is: /discovery → plan mode review → approve → build. But the artifacts from this flow are scattered — plans in one dir, discoveries archived separately, no persistent todo list, no status tracking. The idea is to bundle everything about a feature into one directory and let the lifecycle flow naturally through it.

## What We're Building

A restructuring of dev-toolkit's feature lifecycle system. Each feature gets its own directory under `.project/features/` containing its discovery doc, plan, todo list, and status file. The `/discovery` command drives the full flow: conversational exploration → write discovery → plan mode ceremony → on approval, write plan + todo + update status. The todo list persists to disk (surviving across sessions) but is only updated at milestones or on request — not after every task. When a feature is complete, the whole bundle moves to `.project/archive/features/`.

## Project Type

Internal tooling restructuring (dev-toolkit itself)

## Key Requirements

- `.project/features/<name>/` directory per feature with: discovery.md, plan.md, todo.md, status
- Status lifecycle: discovered → planned → in_progress → complete
- `/discovery` command writes discovery.md (status=discovered), enters plan mode, on approval writes plan.md + todo.md (status=planned), then status=in_progress when building starts
- Todo list updated only at milestones, when user asks, or during /checkpoint — never after each task
- On completion, move feature bundle to `.project/archive/features/`
- `/startup` scans `.project/features/*/status` for active work
- `/checkpoint` syncs todo progress
- Multiple features can be active simultaneously
- Clean up any stale references to removed /planning and /backlog commands

## Users/Audience

Tyler — sole dev-toolkit user, using Claude Code for all project work

## Success Criteria

- `/discovery` drives the full feature lifecycle end-to-end
- Feature state is self-documenting and survives across sessions
- `/startup` reports on active features
- No references to dead /planning or /backlog commands remain

## Technical Preferences

- Language/Framework: Bash, Markdown (standards specs)
- Deployment: N/A (dev-toolkit doesn't deploy)
- Constraints: Backwards compatible — existing projects using old archive structure shouldn't break

## Open Questions

- Should `/upgrade-toolkit` migrate existing archived discoveries/plans into the new features structure, or leave history as-is?
- Should the status file be plain text (just the word) or a tiny YAML with timestamp?

## Next Steps

Plan mode will create implementation plan.

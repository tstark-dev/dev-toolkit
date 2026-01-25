# Project Discovery

**Date:** 2026-01-24
**Status:** complete

## The Idea

Ideas come up during development sessions but don't have a clear home. They're too informal for GitHub issues, too ephemeral for CLAUDE.md, get lost in session summaries, and don't fit in discoveries (which imply intent to plan/build). We need a lightweight way to capture ideas without the pressure of planning or implementation.

## What We're Building

A unified `/ideas` command with three subcommands for capturing, listing, and promoting ideas across projects.

## Project Type

cli-tool (slash command for Claude Code / dev-toolkit)

## Key Requirements

### Subcommands

1. **`/ideas capture [--project <name>]`** - Conversational idea capture
   - Discovery-lite flow: asks 1-2 clarifying questions
   - User can say "just capture it" at any point to skip remaining questions
   - Asks target project if no `--project` flag provided
   - Confirms project path before saving
   - Writes to target project's `.project/ideas/{date}-{slug}.md`

2. **`/ideas list`** - Show current project's ideas only
   - Lists all ideas in `.project/ideas/`
   - Shows title, date, status

3. **`/ideas promote [slug]`** - Graduate idea to discovery
   - No argument: presents interactive picker
   - With slug: direct match, falls back to picker if no match
   - Marks idea as `promoted`
   - Starts `/discovery` in target project, pre-seeded with idea content

### Cross-Project Capture

When capturing an idea for a different project:
1. Agent searches common locations (`~/projects/`, `~/projects/software/personal/`, etc.)
2. If found, confirms: "Is this the project? `<path>`"
3. If yes, proceeds
4. If no or not found, asks user to enter path

### Idea File Format

```markdown
# Idea: {Title}

**Captured:** {date}
**Status:** raw | promoted | dropped

## Context
{Why this came up, what problem it solves}

## Description
{What the idea is}

## Open Questions
{Anything unclear - optional}
```

### Capture Conversation Flow

1. Ask target project (unless `--project` flag provided)
2. User describes the idea
3. 1-2 clarifying questions (escapable with "just capture it")
4. Confirm: project name, full path, summary
5. Write file on confirmation

## Users/Audience

Tyler, working across multiple dev-toolkit managed projects.

## Success Criteria

- Can capture an idea for any project from any project
- Ideas are stored in their respective project's `.project/ideas/`
- Can list ideas in current project
- Can promote an idea to start a discovery session
- Low friction - conversation is helpful but skippable

## Technical Preferences

- Command spec lives in `standards/commands/ideas.md`
- Copied to new projects like other commands
- No external dependencies
- No registry maintenance

## Open Questions

- Should `/ideas list` show status filters? (e.g., `--status raw`)
- What common project locations to search? Need to define the list.

## Next Steps

Run `/planning` to create a detailed implementation plan.

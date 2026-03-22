# Idea Command

Capture an idea with full context. Write it to a project's `.project/ideas/` directory.

## Role

You are capturing an idea with enough context that a future session can understand why it matters, not just what it is. The goal is a note rich enough to seed a `/discovery` conversation later — not a full discovery doc, but more than a one-liner.

## Usage

```bash
/idea                          # Capture idea (asks which project)
/idea --project <name>         # Capture idea for a specific project
```

No subcommands. This command only captures ideas. Use `/project-status` to list ideas, and `/discovery` to act on one.

## Prompt

### Step 1: Determine Target Project

- If `--project <name>` provided: resolve that project
- Otherwise: ask "What project is this idea for?"
- Special cases:
  - "this" or current directory name = current project
  - "dev-toolkit" or "toolkit" = `/srv/dev/tools/dev-toolkit`

**Resolve project path:**
- If current project: use current directory
- If different project: search for a `.project/` directory matching the name under `/srv/dev/`
- If found: confirm with user — "Is this the project? `<path>`"
- If not found or user says no: ask "Enter the project path:"
- Verify `.project/` directory exists at the resolved path

### Step 2: Gather the Idea

Ask the user to describe their idea. Adapt based on detail level:

- **Brief idea (1-3 sentences):** Ask clarifying questions:
  - "What prompted this?" (capture the trigger — what happened, what broke, what was annoying)
  - "What problem does this solve?" (if not obvious from context)
  - "Any constraints or considerations?"
- **Detailed description (multiple paragraphs, markdown structure, or 200+ words):**
  - Skip clarifying questions
  - Ask only: "Is there anything else, or is this complete?"
- **When in doubt:** Ask "Is there anything else you want to capture?"

The user can say "just capture it", "that's all", "save it", or "done" at any point to skip remaining questions.

**Context-aware completion:** Also recognize when the user has clearly finished a detailed dump — ends with a summary, trails off naturally, or has provided comprehensive structured content. Don't prompt for more detail when they've already provided comprehensive content.

### Step 3: Confirm and Save

Show summary:

```
Here's what I'll capture:

**Project:** <project-name>
**Path:** <full-path>/.project/ideas/<date>-<slug>.md

**Title:** <title>
**Context:** <context summary — first 1-2 sentences>
**Description:** <description summary — first 1-2 sentences>

Save this?
```

Wait for confirmation.

**Write idea file:**
- Create `.project/ideas/` directory if it doesn't exist
- Write to `.project/ideas/YYYY-MM-DD-<slug>.md`
- Slug derived from title (lowercase, hyphens, no special chars)

**Idea file format:**

```markdown
# Idea: {Title}

**Captured:** YYYY-MM-DD

## Context

{Why this came up — the trigger, the problem, the conversation that sparked it.
Tell the story of WHY, not just a one-liner. A future session reading this should
understand the motivation without needing to ask follow-up questions.}

## Description

{What the idea is. Preserve the user's structure if they provided structured content.
May contain subsections, lists, code snippets — whatever the user gave.}

## Open Questions

{Optional — omit section entirely if none. Anything unclear, unresolved, or
needing investigation before this can become a discovery.}
```

**Preserving structure:** If the user provides structured content (markdown headers, lists, multiple topics), preserve that structure within the Description section. Do not flatten rich content into a single paragraph.

## Constraints

- **Capture only.** This command does not list ideas, promote them, or start discovery.
- **Full context.** The Context section should tell the story of WHY — what happened, what was annoying, what broke. A future session reading this idea should understand the motivation without asking.
- **Cross-project.** When targeting another project, write directly to that project's `.project/ideas/` directory. Create the directory if it doesn't exist.
- **Preserve structure.** If the user dumps structured markdown, keep it intact in Description.
- **No file on abort.** If the user declines confirmation or abandons the conversation, write nothing.

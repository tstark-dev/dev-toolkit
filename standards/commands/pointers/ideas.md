# Ideas Command

Capture, list, and promote ideas across projects.

## Usage

```bash
/ideas                    # List ideas (default)
/ideas capture            # Capture new idea (asks for project)
/ideas capture --project <name>  # Capture idea for specific project
/ideas list               # List ideas in current project
/ideas promote            # Promote idea to discovery (picker)
/ideas promote <slug>     # Promote specific idea
```

---

## Subcommands

### `/ideas capture [--project <name>]`

Conversational capture of an idea. Discovery-lite flow.

**Process:**

1. **Determine target project**
   - If `--project <name>` provided: use that project
   - Otherwise: ask "What project is this idea for?"
   - Special case: "this" or current directory name = current project

2. **Resolve project path**
   - If current project: use current directory
   - If different project: search for a `.project/` directory matching the name:
     ```bash
     find /srv/dev -maxdepth 4 -name ".project" -type d 2>/dev/null | grep -i "<name>"
     ```
   - If found: confirm with user "Is this the project? `<path>`"
   - If not found or user says no: ask "Enter the project path:"
   - Verify `.project/` directory exists at path

3. **Gather idea details**
   - Ask user to describe the idea
   - **Adapt based on detail level:**
     - **Brief idea (1-3 sentences):** Ask clarifying questions:
       - "What problem does this solve?" (if not obvious)
       - "Any constraints or considerations?"
     - **Detailed description (multiple paragraphs, markdown structure, or 200+ words):**
       - Skip clarifying questions
       - Ask only: "Is there anything else, or is this complete?"
     - **When in doubt:** Ask "Is there anything else you want to capture?"
   - User can say "just capture it" at any point to skip remaining questions

4. **Confirm before saving**
   - Show summary:
     ```
     Here's what I'll capture:

     **Project:** <project-name>
     **Path:** <full-path>/.project/ideas/<date>-<slug>.md

     **Title:** <title>
     **Context:** <context summary>
     **Description:** <description summary>

     Save this?
     ```
   - Wait for confirmation

5. **Write idea file**
   - Create `.project/ideas/` directory if it doesn't exist
   - Write to `.project/ideas/YYYY-MM-DD-<slug>.md`
   - Slug derived from title (lowercase, hyphens, no special chars)

**Idea file format:**

```markdown
# Idea: {Title}

**Captured:** YYYY-MM-DD

## Context

{Why this came up, what problem it solves}

## Description

{What the idea is - may contain subsections if user provided structured content}

## Open Questions

{Anything unclear - optional, omit section if none}
```

**Preserving structure:** If the user provides structured content (markdown headers, lists, multiple topics), preserve that structure within the Description section. Do not flatten rich content into a single paragraph.

---

### `/ideas list`

List all ideas in the current project.

**Process:**

1. Check if `.project/ideas/` exists
   - If not: "No ideas captured yet. Run `/ideas capture` to add one."

2. Read all `.md` files in `.project/ideas/`

3. For each file, extract:
   - Title (from `# Idea: ` line)
   - Date (from filename or `**Captured:**` line)
   - One-liner (first sentence from Context or Description section)

4. Display formatted list:
   ```
   Ideas in <project-name>:

   1. Tab Structure (2026-01-24)
      Organize app into Dashboard | Accounts | Transactions | Budget tabs

   2. Wiki Deploy MCP Autoload (2026-01-24)
      Fix wiki deployment when wiki-mcp isn't configured in session

   2 ideas
   ```

---

### `/ideas promote [slug]`

Graduate an idea to a discovery session.

**Process:**

1. **Find the idea**
   - If `<slug>` provided:
     - Search for file matching `*<slug>*.md` in `.project/ideas/`
     - If exactly one match: use it
     - If no match or multiple matches: fall through to picker
   - If no slug or no match:
     - Present picker with all ideas
     - Format: "Which idea do you want to promote?"
     - Options: list of idea titles

2. **Check for active discovery**
   - **Feature bundles (primary):** Scan `.project/features/*/status` for `discovered` status
   - **Legacy fallback:** Check if `.project/discovery.md` exists
   - If active discovery found: "Active discovery already in progress. Complete or delete it first."
   - Stop if blocked

3. **Start discovery**
   - Inform user: "Starting discovery for: <idea-title>"
   - Pre-seed the discovery conversation with idea content:
     - Read Context and Description from idea file
     - Begin discovery with this context already loaded
   - Proceed with normal `/discovery` flow, but skip initial "describe your idea" since it's already captured

4. **Archive idea file**
   - Move the idea file to `.project/archive/ideas/`
   - Create `.project/archive/ideas/` if it doesn't exist
   - The discovery doc is now the active record; the idea file is preserved for history

---

## Escape Hatch

During capture conversation, user can say any of these to skip remaining questions:
- "just capture it"
- "that's all"
- "save it"
- "done"

Agent should recognize these as signals to stop asking and proceed to confirmation.

**Context-aware completion:** Also recognize when user has clearly finished a detailed dump:
- Ends with a summary or conclusion
- Trails off naturally
- Has provided substantial structured content

Don't prompt for more detail when they've already provided comprehensive content.

---

## Examples

### Capture for current project
```
User: /ideas capture
Agent: What project is this idea for?
User: this one
Agent: Describe your idea...
User: Add dark mode support to the dashboard
Agent: What problem does this solve?
User: just capture it
Agent: Here's what I'll capture:
       **Project:** spending-sentinel
       **Path:** /srv/dev/projects/.../ideas/2026-01-24-dark-mode-support.md
       ...
       Save this?
User: yes
Agent: Idea captured!
```

### Capture for different project
```
User: /ideas capture --project dev-toolkit
Agent: Is this the project? /srv/dev/tools/dev-toolkit
User: yes
Agent: Describe your idea...
...
```

### Detailed dump (skip clarifying questions)
```
User: /ideas capture
Agent: What project is this idea for?
User: this one
Agent: Describe your idea...
User: Tab structure for the app. Here's what I'm thinking:

      ## Tab Order
      Dashboard | Accounts | Transactions | Budget | Debt Tracker

      ## Page Purposes
      - Accounts: View balances, add/edit accounts
      - Budget: Category breakdown with progress bars
      - Debt Tracker: Define debts, payoff strategies

      The key insight is Accounts before Transactions because
      accounts are the foundation.

Agent: Is there anything else, or is this complete?
User: that's it
Agent: Here's what I'll capture:
       **Project:** spending-sentinel
       **Path:** ~/.../ideas/2026-01-24-tab-structure.md
       **Title:** Tab Structure
       ...
       Save this?
```

### List and promote
```
User: /ideas list
Agent: Ideas in dev-toolkit:

       1. Capture Ideas System (2026-01-24)
          Lightweight way to capture ideas without planning pressure

       2. Wiki Deploy MCP Autoload (2026-01-24)
          Fix wiki deployment when wiki-mcp isn't configured in session

       2 ideas

User: /ideas promote
Agent: Which idea do you want to promote?
       > Capture Ideas System
         Wiki Deploy MCP Autoload
User: [selects first]
Agent: Starting discovery for: Capture Ideas System
       [idea file archived to .project/archive/ideas/]
       ...
```

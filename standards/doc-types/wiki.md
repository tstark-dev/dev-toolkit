# Generate Wiki Command

Generate structured wiki documentation pages for a project.

## Usage

```bash
/generate-docs wiki              # Generate pages (default)
/generate-docs wiki deploy       # Deploy to wiki with smart placement
```

## Purpose

Analyze project documentation and codebase to generate appropriate wiki pages in `docs/wiki/`. Only generates pages that are relevant to the project type and available information.

**Scope:** Document **this project only**. Do not document:
- Dev-toolkit (that's infrastructure, not the project)
- Deployment details (machines, ports, hostnames, Traefik configuration)
- Infrastructure setup

Focus on: the project's features, usage, API, architecture, how to run/develop it.

## When to Use

- After project implementation is complete or substantially complete
- When adding wiki documentation to an existing project
- After significant features are added that warrant documentation updates
- When existing wiki pages are outdated or missing

## Prerequisites

Wiki generation benefits from existing docs:
- `docs/codebase-overview.md` - Technical architecture
- `docs/project-overview.md` - Project context and decisions

**Recommended:** Use `/generate-docs all` which generates dependencies first.

## Process

### 0. Pre-flight Checks

**Model check:** If current model is Opus, warn:
```
Note: This doc type runs efficiently on Sonnet.
Consider `/model sonnet` or use `/generate-docs all` for optimized model selection.
```
Proceed after warning.

**Dependency check:** Check for prerequisite docs:
```
if docs/codebase-overview.md missing:
  warn: "Note: Wiki generation benefits from codebase doc. Consider running `/generate-docs codebase` first."

if docs/project-overview.md missing:
  warn: "Note: Wiki generation benefits from overview full. Consider running `/generate-docs overview full` first."
```
Proceed after warnings.

Handle wiki operations based on args parameter.

### No args (default: generate)

Generate wiki documentation pages locally.

#### Process

### 1. Read Existing Documentation

Analyze all available project documentation:
- `README.md` - Project overview
- `.project/discovery.md` - Project purpose, requirements, decisions
- `.project/plans/` - Implementation details
- `.project/CLAUDE_START_HERE.md` - Comprehensive project context (if exists)
- `docs/` directory - Any existing documentation
- Project-specific docs (API.md, ARCHITECTURE.md, etc.)

### 2. Understand Project Type

Determine what kind of project this is:
- MCP server
- Web application
- CLI tool
- Library/package
- Background service
- Infrastructure/deployment

This will inform which wiki page types are relevant.

### 3. Evaluate Relevant Wiki Page Types

From the 13 standard page types, determine which apply to this project:

**Core Pages** (most projects need these):
- **Overview.md** - What it is, why it exists, high-level architecture
- **Getting-Started.md** - Fastest path to running it
- **Installation.md** - Detailed setup instructions
- **Configuration.md** - Config files, environment variables, options
- **Usage.md** - How to use it day-to-day

**API/Interface** (if applicable):
- **Api-Reference.md** - Endpoints, methods, parameters, tools (MCP servers, REST APIs, libraries)

**Support** (if there's content):
- **Troubleshooting.md** - Common issues and solutions
- **Examples.md** - Code examples, use cases

**Development** (if development setup exists):
- **Architecture.md** - System design, components, data flow
- **Development-Setup.md** - How to set up dev environment
- **Testing.md** - How to run tests, test strategy
- **Quick-Reference.md** - Dev cheatsheet: debug endpoints, CLI flags, manual triggers

**Operations** (if deployment exists):
- **Deployment.md** - How to deploy to production
- **Dependencies.md** - What it depends on (external services, APIs, databases)

**Decision Criteria:**
- Only create a page if you have substantial content (>500 words worth of information)
- Prefer fewer comprehensive pages over many thin pages
- Scan code if documentation is insufficient, but prefer existing docs
- Skip pages that don't apply (e.g., no Deployment.md for a library)

### 4. Generate Wiki Pages Using Subagents

**IMPORTANT:** To ensure high-quality docs without context pressure, spawn parallel subagents for page generation.

#### 4.1 Prepare Context Summary

Create a brief context summary (for subagents) containing:
- Project name and type
- Key files to read (README.md, discovery.md, etc.)
- Tech stack
- Main features/components

#### 4.2 Spawn Parallel Subagents

For each relevant page type, spawn a Task agent with `subagent_type: "general-purpose"`:

```
Task: Generate {page-type}.md for wiki

Context:
{context summary from 4.1}

Instructions:
1. Read the relevant project files to gather information
2. Generate comprehensive {page-type} documentation
3. Write to docs/wiki/{page-type}.md
4. Target: dense, information-rich, technical audience

Page type purpose: {description from Page Type Reference section}
```

**Spawn all agents in parallel** (single message with multiple Task tool calls) for efficiency.

#### 4.3 Collect Results

Wait for all subagents to complete. Each will write its page directly to `docs/wiki/`.

**Content Guidelines (included in each subagent prompt):**
- Dense, information-rich content
- Code examples where applicable
- Clear section headers
- Practical, actionable information
- No fluff or marketing language
- Assume technical audience

**Quartz Wiki Page Format:**

The wiki uses Quartz, which derives page titles from filenames. Follow this format:

1. **Filenames**: Use Capitalized-With-Hyphens format
   - `Overview.md`, `Api-Reference.md`, `Getting-Started.md`
   - NOT `overview.md`, `api-reference.md`

2. **Frontmatter with order**: Include `order` field for folder listing sort order
   - Use the order values from the Page Type Reference table
   - This controls the display order on folder index pages

3. **No `# Title` headers**: Quartz auto-generates the page title from the filename
   - Do NOT include an h1 (`# Title`) at the top of the page
   - Start content with `## Section` (h2) or body text

**Example page structure:**
```markdown
---
order: 1
---

## What It Is

wiki-mcp is an MCP server that exposes...

## Core Features

- Feature one
- Feature two
```

NOT:
```markdown
# Overview

## What It Is
...
```

#### 5. Summary

After all subagents complete, output:
- List of pages generated with file sizes
- Note which page types were skipped and why
- Total documentation size
- Next step: Run `/generate-docs wiki deploy` to add to wiki

#### Output Location

All generated pages go to: `docs/wiki/` in project root

Create directory if it doesn't exist.

---

### "deploy"

Deploy generated wiki pages to the self-hosted MkDocs wiki with intelligent placement.

**Prerequisites:**
- Must have already run `/generate-docs wiki` to generate pages in `docs/wiki/`
- Wiki MCP server must be configured in `~/dev-toolkit/mcp-config.json`
- Wiki must be accessible at configured location (SMB mount at `/mnt/machine11/mycloud/apps/mkdocs`)

#### Process

**1. Verify Generated Pages**

Check that `docs/wiki/` exists and contains generated pages:
- If directory doesn't exist or is empty: Error "No wiki pages found. Run /generate-docs wiki first."
- List pages found (Overview.md, Getting-Started.md, etc.)

**2. Analyze Current Wiki Structure**

Scan existing wiki via subprocess to understand current taxonomy.

**Execute via Bash:**
```bash
claude -p "Use mcp__wiki__list_pages() to list all wiki pages. Group them by top-level folder (projects/, homelab/, reference/, campaigns/, logs/). For each top-level folder, show the second-level subdirectories (subtypes). Format as: Bucket > Subtype > (count of pages)" \
  --mcp-config ~/dev-toolkit/mcp-config.json \
  --strict-mcp-config \
  --dangerously-skip-permissions \
  --print
```

Verify expected taxonomy structure exists:
```
docs/
├── projects/              # Active development work ONLY
│   ├── fbnapps/          # Business projects
│   └── personal/         # Personal dev projects
├── homelab/              # ALL infrastructure (ONE home for homelab)
│   ├── services/
│   ├── deployments/
│   └── guides/
├── reference/            # Static knowledge (non-homelab)
│   ├── recipes/
│   ├── guides/
│   └── templates/
├── campaigns/            # ALL D&D content (ONE home for D&D)
│   ├── active/
│   ├── session-logs/
│   └── world/
└── logs/                 # Personal tracking (non-homelab, non-D&D)
    ├── fantasy-football/
    ├── health/
    └── projects/
```

List existing subdirectories under each top-level bucket to detect available subtypes.

**3. Classify Project**

Extract project metadata:
- Project name (from .project/project.yaml or README.md)
- Project type (from .project/project.yaml: mcp-server, web-app, cli-tool, library, etc.)
- Project category (from .project/project.yaml: personal, fbnapps, homelab, etc.)

**Apply taxonomy rules to determine bucket:**

**Rule 1: Active development projects → `projects/`**
- If .project/ directory exists AND project is under active development
- Subtype: `projects/fbnapps/` or `projects/personal/` based on category
- Path: `projects/{category}/{project-name}/`

**Rule 2: Infrastructure/services → `homelab/`**
- If project type is: infrastructure, service, deployment, docker-compose
- Detect subtype: Is this a service config, deployment doc, or how-to guide?
- Path: `homelab/{subtype}/{project-or-topic}/`

**Rule 3: Static reference material → `reference/`**
- If content is: guides, templates, how-tos (non-homelab), recipes
- Detect subtype: What kind of reference? (scan existing subtypes)
- Path: `reference/{subtype}/{topic}/`

**Rule 4: D&D content → `campaigns/`**
- If related to D&D, campaigns, world-building, session logs
- Detect subtype: active campaign, session log, or world-building?
- Path: `campaigns/{subtype}/{campaign-or-topic}/`

**Rule 5: Personal tracking → `logs/`**
- If content is: journals, tracking data, personal notes (non-project)
- Detect subtype: What's being tracked? (fantasy-football, health, projects)
- Path: `logs/{subtype}/{topic}/`

**Rule 6: Doesn't fit → Suggest**
- If none of the above rules match clearly
- Present reasoning for why it doesn't fit
- Suggest creating new bucket or subtype
- Wait for user guidance

**4. Detect or Suggest Subtype**

For buckets with subtypes (homelab, reference, campaigns, logs):

**If subtype clearly matches existing:**
- Use that subtype
- Example: Deploying nginx docs → `homelab/services/nginx/`

**If no clear match, scan content to suggest subtype:**
- Look at existing subtypes in that bucket
- Analyze project content to determine nature
- Propose new subtype with reasoning
- Example: Deploying kubernetes docs → suggest `reference/kubernetes/` (new subtype)

**Subtype suggestion format:**
```
Detected bucket: reference (static knowledge, non-homelab)

Existing subtypes:
- recipes/
- guides/
- templates/

This project appears to be: Kubernetes configuration reference
No existing subtype matches.

Suggest creating new subtype: reference/kubernetes/
Reason: Technical reference material for specific technology

Alternatives:
- reference/guides/kubernetes/ (nest under existing guides)
- reference/templates/kubernetes/ (if primarily config templates)

Create new subtype "kubernetes"? (yes/no/alternative)
```

**5. Present Deployment Plan**

Once bucket and subtype determined, show plan:

```
Classification: Active Development Project
Bucket: projects/personal/
Project: wiki-mcp
Pages: 12 found in docs/wiki/

Deployment Plan:
  Target: projects/personal/wiki-mcp/
  Structure:
    - index.md (folder title: "Wiki-MCP")
    - Overview.md
    - Getting-Started.md
    - Api-Reference.md
    ... (8 more pages)

  Navigation:
    Section: Projects > Personal > Wiki-MCP
    12 pages will be added

Proceed with deployment? (yes/no)
```

**6. Wait for User Approval**

Use AskUserQuestion tool to confirm:
- Show classification reasoning
- Show target path
- Show navigation structure
- Wait for yes/no

If subtype creation needed, get separate approval for that first.

**7. Execute Deployment via Subprocess**

Deploy pages using a subprocess Claude session with wiki MCP access.

**7.1 Prepare deployment data:**

Gather all information needed for deployment:
- Project path (current working directory)
- Target wiki path (from step 5)
- List of pages in `docs/wiki/` with their content
- Project name in Title Case with hyphens

**7.2 Construct deployment prompt:**

Create a detailed prompt for the subprocess that includes:

```
Deploy wiki pages to the wiki.

Project: {project-name}
Source: {project-path}/docs/wiki/
Target: {target-path} (e.g., projects/personal/voice-assistant-client/)

Pages to deploy:
{list each page with filename}

Instructions:

1. Create folder index.md first:
   - Path: {target-path}/index.md
   - Content:
     ---
     title: "{Project-Name}"
     ---
   - Use mcp__wiki__create_page(path="{target-path}/index.md", title="{Project-Name}", content="---\ntitle: \"{Project-Name}\"\n---")

2. For each page in the list:
   a. Read the local file: {project-path}/docs/wiki/{filename}
   b. Remove any # h1 header if present (Quartz uses filename as title)
   c. Determine target: {target-path}/{Capitalized-Filename}.md
   d. Call mcp__wiki__create_page(path=target, title=filename_without_extension, content=processed_content)
   e. Track success/failure

3. Report results in this format:
   Deployment Complete

   Pages deployed: X/Y successful

   Deployed to wiki:
     ✓ Overview.md → {target-path}/Overview.md
     ✓ Getting-Started.md → {target-path}/Getting-Started.md
     ...

   Wiki URL: wiki.local.fbnapps.com

   [If failures:]
   Failed:
     ✗ page-name.md - error message
```

**7.3 Execute subprocess:**

Run deployment via Bash tool:

```bash
cd {project-path} && \
claude -p "{deployment-prompt}" \
  --mcp-config ~/dev-toolkit/mcp-config.json \
  --strict-mcp-config \
  --dangerously-skip-permissions \
  --print
```

**Important:**
- Use `--mcp-config ~/dev-toolkit/mcp-config.json` to load wiki MCP
- Use `--strict-mcp-config` to avoid loading other MCP servers
- Use `--dangerously-skip-permissions` to auto-approve MCP tool usage
- Use `--print` for non-interactive execution
- The subprocess will have wiki MCP tools available even if parent session doesn't
- Escape the prompt properly for bash (use heredoc or careful quoting)

**7.4 Capture and display output:**

The subprocess will output the deployment results. Display them to the user.

**8. Report Results**

```
Deployment Complete

Strategy: Option N ([strategy name])
Pages deployed: X/Y successful

Deployed to wiki:
  ✓ Overview.md → [section]/[path]
  ✓ Getting-Started.md → [section]/[path]
  ✓ Api-Reference.md → [section]/[path]
  ...

Wiki URL: wiki.local.fbnapps.com
Changes should be visible within 1-2 seconds.

[If any failures:]
Failed:
  ✗ page-name.md - [error message]
```

#### Edge Cases

**No generated pages:**
- Error: "No pages found in docs/wiki/. Run /generate-docs wiki first."

**Wiki not accessible:**
- Error: "Cannot connect to wiki. MCP tools not available."
- Suggest checking wiki configuration

**Page already exists in wiki:**
- Ask: "Page X already exists at target location. Overwrite? (yes/no/skip)"
- Handle per user preference

**Empty wiki (fresh installation):**
- Only offer Strategy A (new section per project)
- Note: "Wiki appears empty. Creating initial structure."

**Reorganization conflicts:**
- If Strategy C chosen but moves would break links
- Warn: "Moving N pages may break existing links. Proceed? (yes/no)"

#### Classification Examples

**Example 1: Development project (clear)**
```
Project: mkdocs-mcp
Metadata:
  - .project/ directory exists
  - type: mcp-server
  - category: personal

Classification: Active development project
Bucket: projects/
Subtype: personal/ (from category field)
Target: projects/personal/mkdocs-mcp/

Reasoning: Has .project/ directory indicating active development.
Category field says "personal", so goes under projects/personal/.
```

**Example 2: Infrastructure service**
```
Project: traefik-config
Metadata:
  - type: infrastructure
  - Purpose: Reverse proxy configuration

Classification: Infrastructure
Bucket: homelab/
Subtype: services/ (configuration for a service)
Target: homelab/services/traefik/

Reasoning: Infrastructure type + service configuration = homelab/services/
```

**Example 3: Static reference (existing subtype)**
```
Project: sourdough-recipes
Metadata:
  - type: reference
  - Content: Recipe collection

Classification: Reference material
Bucket: reference/
Subtype: recipes/ (matches existing subtype)
Target: reference/recipes/sourdough/

Reasoning: Recipe content = reference/recipes/ (already exists)
```

**Example 4: Static reference (new subtype needed)**
```
Project: kubernetes-patterns
Metadata:
  - type: reference
  - Content: K8s configuration examples and patterns

Classification: Reference material
Bucket: reference/
Existing subtypes: recipes/, guides/, templates/

Analysis: Technical reference for specific technology.
Not recipes. Could be "guides" but substantial enough for own subtype.
Templates are for starting points, this is examples/patterns.

Suggest: reference/kubernetes/ (new subtype)
Alternative: reference/guides/kubernetes/ (nested)

User approves: Create reference/kubernetes/
Target: reference/kubernetes/patterns/
```

**Example 5: Doesn't fit clearly**
```
Project: workout-tracker
Metadata:
  - type: web-app
  - Purpose: Track personal workouts
  - Status: In development

Analysis:
- Has .project/ so could be projects/personal/
- BUT: Purpose is personal tracking, not a dev project to document
- Content would be usage logs, not technical docs

Present to user:
"This appears to be a personal tracking app. Two options:

Option 1: Treat as development project
  Location: projects/personal/workout-tracker/
  Makes sense if: Documenting the app's code/architecture

Option 2: Treat as personal tracking
  Location: logs/health/workout-tracker/
  Makes sense if: Documenting how to use it for tracking

Which fits better?"

User clarifies: "It's about tracking, not the codebase"
Classification: Personal tracking
Bucket: logs/
Subtype: health/ (workout tracking)
Target: logs/health/workout-tracker/
```

**Example 6: D&D content**
```
Project: westmarch-campaign
Metadata:
  - Content: Campaign world, NPCs, session logs
  - Type: Not a software project

Classification: D&D content
Bucket: campaigns/
Subtype: active/ (current campaign)
Target: campaigns/active/westmarch/

Reasoning: D&D content always goes to campaigns/.
Active campaign = campaigns/active/
```

## Page Type Reference

Each page type has a default `order` value for folder listing sort order. Add `order: N` to frontmatter when generating pages.

| Order | Filename | Purpose |
|-------|----------|---------|
| 1 | Overview.md | What it is, why it exists |
| 2 | Getting-Started.md | Quickstart guide |
| 3 | Installation.md | Detailed setup |
| 4 | Configuration.md | Config options |
| 5 | Usage.md | Day-to-day usage |
| 6 | Api-Reference.md | API/tool documentation |
| 7 | Examples.md | Code examples |
| 8 | Architecture.md | System design |
| 9 | Development-Setup.md | Dev environment |
| 10 | Testing.md | Test guide |
| 11 | Deployment.md | Production deployment |
| 12 | Troubleshooting.md | Common issues |
| 13 | Dependencies.md | External dependencies |
| 14 | Quick-Reference.md | Dev cheatsheet |

### Overview.md (order: 1)
What the project is, core purpose, main features, who it's for, high-level how it works.

### Getting-Started.md (order: 2)
Minimal steps to get running. Prerequisites, basic setup, first operation, verify it works.

### Installation.md (order: 3)
Detailed installation for all scenarios. System requirements, different installation methods, platform-specific notes, verification.

### Configuration.md (order: 4)
Complete configuration guide. All config files, environment variables, options, examples, defaults.

### Usage.md (order: 5)
Day-to-day usage. Common operations, workflows, practical guides, tips and tricks.

### Api-Reference.md (order: 6)
Complete API documentation. For REST APIs: endpoints, methods, parameters, responses. For MCP servers: all tools with schemas. For libraries: public functions/classes.

**Use Obsidian collapsible callouts for a Swagger-like look:**

- Each endpoint/tool in a collapsible callout with `-` suffix
- Color-code by operation type:
  - `[!abstract]-` (blue) — read operations (GET, list, search)
  - `[!success]-` (green) — create operations (POST, create)
  - `[!warning]-` (yellow) — update operations (PUT, PATCH, update)
  - `[!danger]-` (red) — delete operations (DELETE, remove)
- Include parameter table, response JSON, and notes in each callout

**Example format:**
```markdown
> [!abstract]- **get_page** — Read page content
>
> | Parameter | Type | Required | Description |
> |-----------|------|----------|-------------|
> | `path` | string | Yes | Relative path to page |
>
> **Returns:**
> \`\`\`json
> {
>   "path": "projects/wiki-mcp.md",
>   "content": "# Page Title\n\nContent...",
>   "success": true
> }
> \`\`\`

> [!success]- **create_page** — Create a new page
> ...

> [!danger]- **delete_page** — Remove a page
> ...
```

### Examples.md (order: 7)
Practical code examples. Common use cases, real-world scenarios, complete working examples, explanation of examples.

### Architecture.md (order: 8)
System design. Components, data flow, technology choices, design patterns, why things are built this way.

### Development-Setup.md (order: 9)
Set up development environment. Clone repo, install dev dependencies, run in dev mode, development tools.

### Testing.md (order: 10)
Testing guide. Test suite overview, how to run tests, test structure, writing tests, coverage.

### Deployment.md (order: 11)
Production deployment. Environment setup, deployment steps, configuration for production, monitoring, rollback.

### Troubleshooting.md (order: 12)
Common issues and solutions. Error messages, debugging steps, known issues, workarounds.

### Dependencies.md (order: 13)
External dependencies. Required services, third-party APIs, authentication needs, system dependencies, version requirements.

### Quick-Reference.md (order: 14)
Developer cheatsheet. Debug endpoints, CLI flags, environment variables for dev mode, manual triggers, REPL commands, hot-reload, dev-only routes. Terse format: tables, command lists, copy-paste snippets. Only create if project has dev/debug operations worth documenting.

---

## Example Usage

### Example 1: Generate Only

```
User: /generate-docs wiki

Claude:
1. Reads README.md, .project/discovery.md, .project/CLAUDE_START_HERE.md
2. Analyzes project type: MCP server
3. Evaluates which pages apply:
   - Overview.md ✓ (core project info available)
   - Getting-Started.md ✓ (setup steps clear)
   - Installation.md ✓ (installation documented)
   - Configuration.md ✓ (env vars documented)
   - Usage.md ✓ (usage patterns documented)
   - Api-Reference.md ✓ (11 MCP tools to document)
   - Troubleshooting.md ✓ (common issues documented)
   - Architecture.md ✓ (system design documented)
   - Development-Setup.md ✓ (dev setup exists)
   - Testing.md ✓ (45 tests exist)
   - Deployment.md ✓ (deployment process documented)
   - Examples.md ✓ (example workflows available)
   - Dependencies.md ✓ (external services documented)
4. Generates 13 wiki pages in docs/wiki/ (Capitalized filenames, no # headers)
5. Outputs summary:
   "Generated 13 wiki pages (~148 KB total):
    - Overview.md (4.8 KB)
    - Getting-Started.md (4.8 KB)
    ...

    Next: Run /generate-docs wiki deploy to add to wiki"
```

### Example 2: Generate and Deploy (Development Project)

```
User: /generate-docs wiki deploy

Claude:
1. Verifies docs/wiki/ contains 12 generated pages ✓

2. Scans wiki structure via mcp__wiki__list_pages()
   Found taxonomy buckets:
   - projects/fbnapps/ (3 projects)
   - projects/personal/ (2 projects)
   - homelab/services/ (5 services)
   - reference/recipes/ (12 recipes)

3. Extracts project metadata:
   Project: wiki-mcp
   Type: mcp-server
   Category: personal
   Status: Active development (.project/ exists)

4. Applies classification rules:
   Rule 1 match: Active development project
   Bucket: projects/
   Subtype: personal/ (from category)
   Target: projects/personal/wiki-mcp/

5. Presents deployment plan:

   Classification: Active Development Project
   Bucket: projects/personal/
   Project: wiki-mcp
   Pages: 12 found

   Deployment Plan:
     Target: projects/personal/wiki-mcp/
     Navigation: Projects > Personal > Wiki-MCP

     Pages to deploy:
       index.md (title: "Wiki-MCP")
       Overview.md → projects/personal/wiki-mcp/Overview.md
       Getting-Started.md → projects/personal/wiki-mcp/Getting-Started.md
       Api-Reference.md → projects/personal/wiki-mcp/Api-Reference.md
       ... (8 more)

   Proceed? (yes/no)

6. User confirms: yes

7. Executes deployment:
   ✓ Created projects/personal/wiki-mcp/index.md (folder title)
   ✓ Created projects/personal/wiki-mcp/Overview.md
   ✓ Created projects/personal/wiki-mcp/Getting-Started.md
   ✓ Created projects/personal/wiki-mcp/Api-Reference.md
   ... (8 more)

8. Reports:
   Deployment Complete

   Target: projects/personal/mkdocs-mcp/
   Pages: 12/12 deployed successfully
   Navigation: Projects > Personal > MkDocs-MCP

   Wiki URL: wiki.local.fbnapps.com
   Changes visible within 1-2 seconds.
```

### Example 3: Deploy with New Subtype

```
User: /generate-docs wiki deploy

Claude:
1. Verifies docs/wiki/ contains 8 generated pages ✓

2. Scans wiki structure
   reference/ bucket exists
   Existing subtypes: recipes/, guides/, templates/

3. Extracts project metadata:
   Project: kubernetes-patterns
   Content: K8s config examples, best practices
   Type: reference

4. Applies classification:
   Rule 3 match: Static reference material
   Bucket: reference/

   Subtype analysis:
   - Not recipes
   - Could be guides/ but substantial tech-specific content
   - Not templates (examples, not starting points)

   Suggest new subtype: kubernetes/

5. Presents suggestion:

   Classification: Reference Material
   Bucket: reference/

   Existing subtypes:
   - recipes/
   - guides/
   - templates/

   Content analysis: Technical reference for Kubernetes
   Suggestion: Create new subtype "kubernetes/"

   Reason: Substantial technology-specific reference material.
   Not a general guide, specific to K8s.

   Alternatives:
   - reference/guides/kubernetes/ (nest under guides)
   - reference/templates/kubernetes/ (if primarily templates)

   Create new subtype "kubernetes"? (yes/no/alternative)

6. User confirms: yes

7. Executes:
   ✓ Created reference/kubernetes/ subtype
   ✓ Deployed 8 pages to reference/kubernetes/patterns/
   ✓ Updated navigation: Reference > Kubernetes > Patterns

8. Reports:
   Deployment Complete

   New subtype created: reference/kubernetes/
   Target: reference/kubernetes/patterns/
   Pages: 8/8 deployed successfully

   Wiki URL: wiki.local.fbnapps.com
```

---

## Edge Cases

### Generate (no args)

**Minimal documentation:**
Generate fewer pages (overview, getting-started, configuration minimum). Note which pages were skipped due to insufficient content.

**Existing docs/wiki/ directory:**
Ask: "docs/wiki/ exists. Overwrite? (yes/no)"

**No .project/ directory:**
Scan README.md and code only. Generate what you can based on available information.

**Multiple audiences (user docs vs dev docs):**
Create all relevant pages. Use clear section headers to separate concerns within pages.

### Deploy

Covered in "deploy" section above under "Edge Cases"

---

## Success Criteria

### Generation

**Minimal documentation:**
Generate fewer pages (overview, getting-started, configuration minimum). Note which pages were skipped due to insufficient content.

**Existing docs/wiki/ directory:**
Ask: "docs/wiki/ exists. Overwrite? (yes/no)"

**No .project/ directory:**
Scan README.md and code only. Generate what you can based on available information.

**Multiple audiences (user docs vs dev docs):**
Create all relevant pages. Use clear section headers to separate concerns within pages.

## Success Criteria

### Generation

Generated wiki should:
- Have only relevant pages (no thin/empty pages)
- Provide complete information for each page type included
- Be immediately useful to someone learning the project
- Accurately reflect the current project state
- Cross-reference between pages where helpful
- Include practical examples and code samples

### Deployment

Successful deployment should:
- Present intelligent placement options based on actual wiki structure
- Explain reasoning for each option clearly
- Complete without errors (all pages deployed)
- Maintain wiki navigation consistency
- Be reversible (can delete section if needed)
- Preserve existing wiki structure unless explicitly reorganizing

---

## Future Enhancements

(Not part of initial implementation)
- Incremental updates (update only changed pages)
- Custom page types per project
- Wiki template customization
- Automatic screenshots/diagrams
- Rule learning (auto-select strategy based on user history)
- Link validation and updating during reorganization

---

## Notes

**Generation:**
- Focus on quality over quantity - better to have 5 great pages than 13 mediocre ones
- Use existing documentation whenever possible - don't reinvent content
- Scan code as a last resort - documentation should be source of truth

**Deployment:**
- Always present options, never auto-deploy without user approval
- Explain reasoning so user understands trade-offs
- Detect patterns to make intelligent recommendations
- Conservative by default - prefer simpler strategies over complex reorganizations
- Warn before any reorganization that moves existing pages

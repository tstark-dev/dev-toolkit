# Generate Wiki Command

Generate structured wiki documentation pages for a project.

## Usage

```bash
/generate-wiki              # Generate pages (default)
/generate-wiki deploy       # Deploy to wiki with smart placement
```

## Purpose

Analyze project documentation and codebase to generate appropriate wiki pages in `docs/wiki/`. Only generates pages that are relevant to the project type and available information.

## When to Use

- After project implementation is complete or substantially complete
- When adding wiki documentation to an existing project
- After significant features are added that warrant documentation updates
- When existing wiki pages are outdated or missing

## Process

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
- **overview.md** - What it is, why it exists, high-level architecture
- **getting-started.md** - Fastest path to running it
- **installation.md** - Detailed setup instructions
- **configuration.md** - Config files, environment variables, options
- **usage.md** - How to use it day-to-day

**API/Interface** (if applicable):
- **api-reference.md** - Endpoints, methods, parameters, tools (MCP servers, REST APIs, libraries)

**Support** (if there's content):
- **troubleshooting.md** - Common issues and solutions
- **examples.md** - Code examples, use cases

**Development** (if development setup exists):
- **architecture.md** - System design, components, data flow
- **development-setup.md** - How to set up dev environment
- **testing.md** - How to run tests, test strategy

**Operations** (if deployment exists):
- **deployment.md** - How to deploy to production
- **dependencies.md** - What it depends on (external services, APIs, databases)

**Decision Criteria:**
- Only create a page if you have substantial content (>500 words worth of information)
- Prefer fewer comprehensive pages over many thin pages
- Scan code if documentation is insufficient, but prefer existing docs
- Skip pages that don't apply (e.g., no deployment.md for a library)

### 4. Generate Wiki Pages

For each relevant page type:

1. **Extract information** from documentation first
2. **Scan code** only if documentation gaps exist
3. **Structure content** according to page type purpose
4. **Write markdown** to `docs/wiki/{page-type}.md`
5. **Cross-reference** other wiki pages where relevant

**Content Guidelines:**
- Dense, information-rich content
- Code examples where applicable
- Clear section headers
- Practical, actionable information
- No fluff or marketing language
- Assume technical audience

#### 5. Summary

After generation, output:
- List of pages generated with file sizes
- Note which page types were skipped and why
- Total documentation size
- Next step: Run `/generate-wiki deploy` to add to wiki

#### Output Location

All generated pages go to: `docs/wiki/` in project root

Create directory if it doesn't exist.

---

### "deploy"

Deploy generated wiki pages to the self-hosted MkDocs wiki with intelligent placement.

**Prerequisites:**
- Must have already run `/generate-wiki` to generate pages in `docs/wiki/`
- MCP tools must be available (mcp__mkdocs__* functions)
- Wiki must be accessible at configured location

#### Process

**1. Verify Generated Pages**

Check that `docs/wiki/` exists and contains generated pages:
- If directory doesn't exist or is empty: Error "No wiki pages found. Run /generate-wiki first."
- List pages found (overview.md, getting-started.md, etc.)

**2. Analyze Current Wiki Structure**

Use `mcp__mkdocs__list_pages()` to scan existing wiki.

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
Project: mkdocs-mcp
Pages: 12 found in docs/wiki/

Deployment Plan:
  Target: projects/personal/mkdocs-mcp/
  Structure:
    - Overview: projects/personal/mkdocs-mcp/overview.md
    - Getting Started: projects/personal/mkdocs-mcp/getting-started.md
    - API Reference: projects/personal/mkdocs-mcp/api-reference.md
    ... (9 more pages)

  Navigation:
    Section: Projects > Personal > MkDocs-MCP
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

**7. Execute Deployment**

**For each generated page in docs/wiki/:**
1. Read page content from local file: `docs/wiki/{page-name}.md`
2. Determine target path: `{bucket}/{subtype}/{project-name}/{page-name}.md`
   - Example: `projects/personal/mkdocs-mcp/overview.md`
3. Determine section for navigation: `{Bucket} > {Subtype} > {Project}`
   - Example: Section "Projects > Personal > MkDocs-MCP"
4. Call `mcp__mkdocs__create_page(path, title, content, section)`
5. Track success/failure for each page

**If new subtype needs creation:**
1. Create empty `.gitkeep` or `index.md` in new subtype directory first
2. Update navigation to include new subtype section
3. Then deploy project pages under that subtype

**8. Report Results**

```
Deployment Complete

Strategy: Option N ([strategy name])
Pages deployed: X/Y successful

Deployed to wiki:
  ✓ overview.md → [section]/[path]
  ✓ getting-started.md → [section]/[path]
  ✓ api-reference.md → [section]/[path]
  ...

Wiki URL: wiki.local.fbnapps.com
Changes should be visible within 1-2 seconds.

[If any failures:]
Failed:
  ✗ page-name.md - [error message]
```

#### Edge Cases

**No generated pages:**
- Error: "No pages found in docs/wiki/. Run /generate-wiki first."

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

### overview.md
What the project is, core purpose, main features, who it's for, high-level how it works.

### getting-started.md
Minimal steps to get running. Prerequisites, basic setup, first operation, verify it works.

### installation.md
Detailed installation for all scenarios. System requirements, different installation methods, platform-specific notes, verification.

### configuration.md
Complete configuration guide. All config files, environment variables, options, examples, defaults.

### usage.md
Day-to-day usage. Common operations, workflows, practical guides, tips and tricks.

### api-reference.md
Complete API documentation. For REST APIs: endpoints, methods, parameters, responses. For MCP servers: all tools with schemas. For libraries: public functions/classes.

### troubleshooting.md
Common issues and solutions. Error messages, debugging steps, known issues, workarounds.

### architecture.md
System design. Components, data flow, technology choices, design patterns, why things are built this way.

### development-setup.md
Set up development environment. Clone repo, install dev dependencies, run in dev mode, development tools.

### testing.md
Testing guide. Test suite overview, how to run tests, test structure, writing tests, coverage.

### deployment.md
Production deployment. Environment setup, deployment steps, configuration for production, monitoring, rollback.

### examples.md
Practical code examples. Common use cases, real-world scenarios, complete working examples, explanation of examples.

### dependencies.md
External dependencies. Required services, third-party APIs, authentication needs, system dependencies, version requirements.

---

## Example Usage

### Example 1: Generate Only

```
User: /generate-wiki

Claude:
1. Reads README.md, .project/discovery.md, .project/CLAUDE_START_HERE.md
2. Analyzes project type: MCP server
3. Evaluates which pages apply:
   - overview.md ✓ (core project info available)
   - getting-started.md ✓ (setup steps clear)
   - installation.md ✓ (installation documented)
   - configuration.md ✓ (env vars documented)
   - usage.md ✓ (usage patterns documented)
   - api-reference.md ✓ (11 MCP tools to document)
   - troubleshooting.md ✓ (common issues documented)
   - architecture.md ✓ (system design documented)
   - development-setup.md ✓ (dev setup exists)
   - testing.md ✓ (45 tests exist)
   - deployment.md ✓ (deployment process documented)
   - examples.md ✓ (example workflows available)
   - dependencies.md ✓ (external services documented)
4. Generates 13 wiki pages in docs/wiki/
5. Outputs summary:
   "Generated 13 wiki pages (~148 KB total):
    - overview.md (4.8 KB)
    - getting-started.md (4.8 KB)
    ...

    Next: Run /generate-wiki deploy to add to wiki"
```

### Example 2: Generate and Deploy (Development Project)

```
User: /generate-wiki deploy

Claude:
1. Verifies docs/wiki/ contains 12 generated pages ✓

2. Scans wiki structure via mcp__mkdocs__list_pages()
   Found taxonomy buckets:
   - projects/fbnapps/ (3 projects)
   - projects/personal/ (2 projects)
   - homelab/services/ (5 services)
   - reference/recipes/ (12 recipes)

3. Extracts project metadata:
   Project: mkdocs-mcp
   Type: mcp-server
   Category: personal
   Status: Active development (.project/ exists)

4. Applies classification rules:
   Rule 1 match: Active development project
   Bucket: projects/
   Subtype: personal/ (from category)
   Target: projects/personal/mkdocs-mcp/

5. Presents deployment plan:

   Classification: Active Development Project
   Bucket: projects/personal/
   Project: mkdocs-mcp
   Pages: 12 found

   Deployment Plan:
     Target: projects/personal/mkdocs-mcp/
     Navigation: Projects > Personal > MkDocs-MCP

     Pages to deploy:
       overview.md → projects/personal/mkdocs-mcp/overview.md
       getting-started.md → projects/personal/mkdocs-mcp/getting-started.md
       api-reference.md → projects/personal/mkdocs-mcp/api-reference.md
       ... (9 more)

   Proceed? (yes/no)

6. User confirms: yes

7. Executes deployment:
   ✓ Created projects/personal/mkdocs-mcp/overview.md
   ✓ Created projects/personal/mkdocs-mcp/getting-started.md
   ✓ Created projects/personal/mkdocs-mcp/api-reference.md
   ... (9 more)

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
User: /generate-wiki deploy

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
For now: Report that docs/wiki/ exists and ask user how to proceed (overwrite, skip existing, merge).
Future: Handle intelligently with user preference.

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
For now: Report that docs/wiki/ exists and ask user how to proceed (overwrite, skip existing, merge).
Future: Handle intelligently with user preference.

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

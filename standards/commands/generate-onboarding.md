# Generate Onboarding Command

Create comprehensive project context document for Claude sessions.

## Purpose

Generate `CLAUDE_START_HERE.md` containing complete project context including architecture, database schemas, API endpoints, tech stack, and implementation state. Optimized for Claude consumption, not human readability.

## When to Use

- After /discovery and initial /planning (project structure established)
- After significant architectural changes
- When database schema changes
- When onboarding document is outdated or missing
- Before long gaps in development

## Process

### 1. Gather Project Information

Read and analyze:
- `.project/discovery.md` - Project purpose, requirements, decisions
- `.project/project.yaml` - Deployment config, metadata
- `.project/plans/` - All implementation plans
- `.project/backlog.md` - Current work queue
- `.project/status.md` - Current progress
- `README.md` - User-facing overview
- `CLAUDE.md` - Claude-specific instructions

### 2. Analyze Codebase Structure

Examine:
- Application entry points
- Directory structure and organization
- Key modules/components
- Configuration files
- Environment variables
- Dependencies (package.json, requirements.txt, go.mod, etc.)

### 3. Extract Technical Details

#### Database Schemas
If project uses databases, document:
- Database type (PostgreSQL, MySQL, MongoDB, etc.)
- All tables/collections with full schemas:
  ```
  Table: users
    - id: SERIAL PRIMARY KEY
    - email: VARCHAR(255) UNIQUE NOT NULL
    - password_hash: VARCHAR(255) NOT NULL
    - created_at: TIMESTAMP DEFAULT NOW()

  Indexes:
    - idx_users_email ON users(email)

  Relations:
    - users.id → posts.user_id (one-to-many)
  ```
- Migration files location
- Seeding strategy
- Connection configuration

#### API Endpoints
If HTTP/gRPC service, document:
- Base URL / hostname
- All endpoints with:
  - Method + Path (GET /api/users/:id)
  - Purpose
  - Request schema
  - Response schema
  - Authentication requirements
  - Example calls

#### Environment Configuration
- Required environment variables
- Optional configuration
- Default values
- Where configs are loaded

#### External Dependencies
- Third-party APIs used
- Authentication methods
- Rate limits
- Required credentials

### 4. Document Architecture Decisions

From discovery.md and code:
- Why this tech stack?
- Key architectural patterns used
- Trade-offs made
- What was considered and rejected
- Design constraints

### 5. Generate Document

Create `.project/CLAUDE_START_HERE.md` with sections:

```markdown
# Project Context: {{PROJECT_NAME}}

## Part 1: Project Overview
- Purpose and goals (from discovery.md)
- User/stakeholder needs
- Success criteria

## Part 2: Technical Architecture
- Tech stack with rationale
- System architecture diagram (text-based)
- Component overview
- Data flow

## Part 3: Database Schema
(Complete schema documentation if applicable)

## Part 4: API Reference
(Complete endpoint documentation if applicable)

## Part 5: Directory Structure
- Full tree with purpose of each major directory
- Key files and their roles
- Where to find specific functionality

## Part 6: Configuration
- Environment variables
- Config files
- Secrets management
- Deployment config

## Part 7: Development Workflow
- How to run locally
- How to run tests
- How to build
- How to deploy

## Part 8: Implementation Status
- What's complete (from backlog.md)
- What's in progress (from status.md)
- What's planned (from backlog.md)
- Known issues/blockers

## Part 9: Key Design Decisions
- Why choices were made (from discovery.md)
- Constraints and trade-offs
- Future considerations

## Part 10: Quick Reference
- Common tasks and how to do them
- Where to find things
- Reading priority for new sessions
```

### 6. Format for Claude

- Dense, information-rich
- Code-heavy examples
- Complete schemas, not summaries
- No fluff or repetition
- Assumes Claude is the reader
- Cross-references to actual files

## Output Location

`.project/CLAUDE_START_HERE.md`

## Example Usage

```
User: /generate-onboarding

Claude:
1. Reads all project files
2. Analyzes codebase structure
3. Extracts database schemas from migrations/models
4. Documents API endpoints from route definitions
5. Captures architecture decisions from discovery
6. Generates comprehensive context document
7. Saves to .project/CLAUDE_START_HERE.md

"Generated complete project context document. Future sessions can read
.project/CLAUDE_START_HERE.md for full project understanding."
```

## Template Placeholders

When generating, replace:
- `{{PROJECT_NAME}}` - From project.yaml
- `{{PROJECT_TYPE}}` - From project.yaml
- `{{TECH_STACK}}` - From discovery.md or detected from code
- `{{DATABASE_TYPE}}` - Detected from dependencies/code
- `{{API_PROTOCOL}}` - From project.yaml (http/grpc)

## Edge Cases

**No database:**
Skip Part 3 entirely, note "No database (stateless service)"

**No API:**
Skip Part 4 entirely, note "No API endpoints (CLI tool / background worker)"

**Early stage project (no implementation yet):**
- Document what's planned
- Include architecture from discovery.md
- Note "Implementation pending"

**Complex multi-service project:**
- Create subsections for each service
- Document inter-service communication
- Include service dependency graph

## Success Criteria

Generated document should enable a fresh Claude session to:
- Understand project purpose and architecture in <5 minutes
- Know complete database schema without reading migrations
- Know all API endpoints without reading route files
- Understand key design decisions and constraints
- Know where to find any piece of functionality
- Resume implementation work immediately

## Update Strategy

Regenerate when:
- Database schema changes
- New API endpoints added
- Architecture changes
- Tech stack changes
- Major features completed

Do NOT regenerate for:
- Minor bug fixes
- Small refactors
- Documentation updates
- Routine implementation work

## Notes

- This document is for Claude, not humans
- Optimize for information density
- Include complete schemas, not summaries
- Cross-reference actual files extensively
- Assume reader has full filesystem access
- No need for beginner explanations

# Overview Generation

Generate project overview documentation.

## Usage

```
/generate-docs overview [mini|full]
```

## Subcommands

- **full** - Generate `docs/project-overview.md` (what it is, why it exists)
- **mini** - Generate `docs/mini-overview.md` (compressed context for Claude)

## Dependency Chain

```
codebase → overview full → overview mini
```

- **overview full** benefits from `docs/codebase-overview.md`
- **overview mini** compresses `docs/project-overview.md`

For best quality, run `/generate-docs all` which handles ordering automatically.

## Process

1. If no subcommand provided, show:
   ```
   Overview doc types:
   - /generate-docs overview full  → docs/project-overview.md (what/why)
   - /generate-docs overview mini  → docs/mini-overview.md (compressed context)

   Recommended: /generate-docs all (generates in optimal order)
   ```

2. If subcommand is `full`:
   - Read spec: `/srv/dev/tools/dev-toolkit/standards/doc-types/overview-full.md`
   - Execute its Process section

3. If subcommand is `mini`:
   - Read spec: `/srv/dev/tools/dev-toolkit/standards/doc-types/overview-mini.md`
   - Execute its Process section

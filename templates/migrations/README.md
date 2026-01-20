# Project Schema Migrations

This directory contains migration files for project.yaml schema changes.

## Migration File Format

```yaml
from_version: "1.0"
to_version: "1.1"

changes:
  - action: add_field
    path: "deployment.healthcheck"
    default: "/health"
    description: "HTTP endpoint for Traefik health checks"
    used_by: "bin/traefik-config"

  - action: add_field
    path: "deployment.timeout"
    default: 30
    description: "Container startup timeout in seconds"
    used_by: "bin/dev deploy"
```

## Migration Actions

### add_field
Adds a new field to project.yaml with a default value.

**Required fields:**
- `path`: Dot-notation path to field (e.g., "deployment.healthcheck")
- `default`: Default value to set
- `description`: What this field is for
- `used_by`: Which tool/script uses this field

## Creating a New Migration

1. Increment version in `../CURRENT_SCHEMA_VERSION`
2. Create `project-schema-X.Y-to-X.Z.yaml`
3. Document all changes with context
4. Update bin/dev to use new schema features

## Applying Migrations

Users run: `dev update-schema`

This will:
1. Read current schema_version from .project/project.yaml
2. Find all migrations between current → latest
3. Apply sequentially
4. Update schema_version in project.yaml

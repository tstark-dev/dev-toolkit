# Observability Audit: <project-name>

**Date:** YYYY-MM-DD
**Declared Tier:** [standard | traced | undeclared]
**Library:** [fbnapps-logging installed | not installed]
**Extras:** [bare | trace-ready | traced | n/a]

## Compliance Summary

| Check | Status |
|-------|--------|
| Using fbnapps-logging | ✓ / ✗ |
| Single configure call at startup | ✓ / ✗ |
| All loggers via get_logger() | ✓ / ✗ |
| No f-string log messages | ✓ / ✗ |
| No print() logging | ✓ / ✗ |
| No direct structlog.configure() | ✓ / ✗ |
| Tier declared in project.yaml | ✓ / ✗ |
| [Traced] Custom spans present | ✓ / ✗ / n/a |
| [Traced] OTEL env vars configured | ✓ / ✗ / n/a |

## Findings

### HIGH
[findings with file, line, issue, fix]

### MEDIUM
[findings]

### LOW
[findings]

## Field Usage Report

**Known fields used:** [list]
**Unknown fields (→ context):** [list with frequency counts]
**Promotion candidates:** [fields used 5+ times worth adding to schema]

## Remediation Steps

[Ordered list — what to do first, what to do last. Specific commands and code changes.]
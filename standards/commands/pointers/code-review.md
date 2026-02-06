# Code Review Command

Comprehensive code review against discovery document and best practices.

## Usage

```bash
/code-review
```

## Prompt

I need a comprehensive code review of this project against all discovery documents.

CONTEXT:
- Discovery documents: .project/discoveries/*.md (read ALL discovery docs including archived ones)
- Review checklist: .claude/templates/review-checklist.md

PROCESS:
1. First, read and understand ALL discovery documents (including archived ones in .project/discoveries/)
2. Run automated tools (linting, type checking, test coverage)
3. Work through each section of the review checklist systematically
4. For each issue found:
   - Severity: CRITICAL | HIGH | MEDIUM | LOW
   - Location: File and line number
   - Issue: What's wrong
   - Why: Why it matters
   - Fix: Specific recommendation

OUTPUT:
Create .project/reviews/YYYY-MM-DD-review.md with:
- Executive summary (discovery alignment, major concerns)
- Automated tool results
- Checklist findings (organized by severity)
- Recommendations prioritized by impact

Focus on:
- Overengineering (unnecessary complexity)
- Verbosity (could be more concise)
- Best practice violations
- Discovery document misalignment

Be direct and specific. I want actionable fixes, not vague suggestions.

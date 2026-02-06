# Code Review Checklist

## Pre-Review: Automated Tools
- [ ] Run linter (ruff/pylint for Python, eslint for TypeScript)
- [ ] Run type checker (mypy/pyright)
- [ ] Run security scan (bandit for Python, npm audit)
- [ ] Check test coverage (pytest-cov)

## 1. Discovery Alignment
- [ ] Does code match discovery document intent?
- [ ] Are all stated requirements addressed?
- [ ] Any scope creep or missing features?

## 2. Architecture & Design
- [ ] Clear separation of concerns?
- [ ] Appropriate abstraction levels?
- [ ] Overengineered patterns (premature abstraction)?
- [ ] Missing abstractions (copy-paste code)?
- [ ] Dependency direction correct?

## 3. Code Quality
- [ ] Functions < 50 lines (unless justified)?
- [ ] Clear, descriptive naming?
- [ ] Excessive verbosity (could be simpler)?
- [ ] Dead code or unused imports?
- [ ] Magic numbers/strings extracted to constants?

## 4. Error Handling & Edge Cases
- [ ] Appropriate error handling?
- [ ] Input validation present?
- [ ] Edge cases considered?
- [ ] Graceful degradation?

## 5. Testing
- [ ] Test coverage adequate (>80%)?
- [ ] Tests clear and maintainable?
- [ ] Integration tests where needed?
- [ ] Mock usage appropriate (not over-mocked)?

## 6. Performance & Scalability
- [ ] Obvious performance issues?
- [ ] N+1 queries or inefficient loops?
- [ ] Resource leaks (connections, files)?
- [ ] Scalability bottlenecks?

## 7. Security
- [ ] Input sanitization?
- [ ] Secrets properly managed?
- [ ] SQL injection risks?
- [ ] Authentication/authorization correct?

## 8. Documentation
- [ ] README accurate and complete?
- [ ] Complex logic explained?
- [ ] API documentation present?
- [ ] Discovery doc still accurate?

## 9. Maintenance & Operations
- [ ] Logging appropriate (not too verbose/sparse)?
- [ ] Configuration externalized?
- [ ] Deployment documented?
- [ ] Monitoring/observability hooks?

## 10. Standards Compliance
- [ ] Follows team/project conventions?
- [ ] Consistent with other projects?
- [ ] Docker best practices (if applicable)?
- [ ] MCP server standards (if applicable)?

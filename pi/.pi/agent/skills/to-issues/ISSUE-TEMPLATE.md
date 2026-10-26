# Issue Template

```markdown
## Parent
Reference to the parent issue, PRD, or spec. Omit if none.

## What to build
Describe the end-to-end behavior for this slice.
Avoid file paths. Include a compact shape or contract only if it captures the decision better than prose.

## Acceptance criteria
- [ ] Criterion 1
- [ ] Criterion 2
- [ ] Criterion 3

## Blocked by
- Reference to blocking issue(s)

Or: `None - can start immediately`.
```

## Rules

- Each issue should represent one thin vertical slice.
- Acceptance criteria should be independently verifiable.
- Prefer implementation freedom with a clear behavioral target.
- Blockers should be real, not speculative.
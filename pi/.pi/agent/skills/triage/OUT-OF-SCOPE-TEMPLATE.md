# Out-of-Scope Template

Use this when a durable rejection memory file such as `.out-of-scope/<concept>.md` exists or would be useful.

```markdown
# <Concept Name>

## Decision
This request is out of scope for the project.

## Why this is out of scope
Explain the durable reason:
- project focus or philosophy
- architectural constraint
- strategic trade-off
- maintenance cost

## Prior requests
- #123 — short description
- #456 — short description
```

## Rules

- One file per concept, not per issue.
- Prefer durable reasons over temporary ones like timing or bandwidth.
- Update an existing concept file when a new issue matches it.
- Link the issue from the file and the file from the issue comment.
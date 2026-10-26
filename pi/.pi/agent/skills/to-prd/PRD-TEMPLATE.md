# PRD Template

```markdown
## Problem Statement
Describe the problem from the user's perspective.

## Solution
Describe the solution from the user's perspective.

## User Stories
1. As a <actor>, I want <feature>, so that <benefit>
2. As a <actor>, I want <feature>, so that <benefit>

## Implementation Decisions
- Modules or workflows affected
- Stable interfaces or contracts that matter
- Architectural decisions
- Schema or API changes
- Explicit assumptions

## Testing Decisions
- What external behavior should be tested
- Which modules or seams matter most
- Any relevant prior art in the repo

## Out of Scope
- Non-goal 1
- Non-goal 2

## Further Notes
Anything else needed for implementers or reviewers.
```

## Rules

- Prefer durable behavior and contract language over file paths.
- Make scope and non-goals explicit.
- User stories should be numerous enough to cover the feature from multiple angles.
- Testing guidance should focus on behavior, not implementation detail.
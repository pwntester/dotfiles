# Max Review Checklist

A compact checklist distilled from the local `max-review` prompt and the XBOW code-review standards.

Use this only for XBOW TypeScript/Node work.

## What to look for

### 1. Type safety
High-signal issues:
- dangerous `{}` types
- avoidable `as` casts without prior narrowing
- non-null assertions or unchecked optional access
- `null` where `undefined` is the repo convention
- hand-rolled types where an existing schema/type should drive inference

### 2. Validation and schemas
Look for:
- missing validation at trust boundaries
- schemas defined but not actually used to validate input
- runtime fallbacks that should be `.default()` in schemas/config
- `.optional().default(...)` combinations
- ad-hoc validation where schema refinements or named schemas would be clearer

### 3. Existing helpers and patterns
Prefer established helpers and repo-native utilities over one-off logic.
Common smells:
- custom filtering/mapping where an existing helper exists
- duplicated helpers that should be extracted or reused
- manual plumbing that ignores existing schemas/utilities/patterns

### 4. Function shape and locality
Look for:
- long or mixed-responsibility functions
- trivial helpers extracted too early
- logic placed far from the decision point it belongs to
- repeated endpoint/map/merge patterns that deserve a local helper

### 5. Comments and clarity
Flag:
- non-obvious behavior without explanation
- stale comments that no longer match the code
- ambiguous naming or references like “our system” without context

### 6. Imports and module hygiene
Look for:
- messy or fragmented imports
- missing type imports where they improve clarity
- missing exports that force awkward imports elsewhere
- new patterns that fight the surrounding module structure

## Severity guidance

- **P1** — clearly dangerous or likely to cause bugs / bad data / broken invariants
- **P2** — important maintainability, correctness, or clarity issue worth fixing before merge
- **P3** — suggestion or cleanup; mention only if it materially helps

## Top recurring Max-style patterns

1. Avoid `{}` types.
2. Prefer schema defaults over runtime fallbacks.
3. Validate at boundaries.
4. Reuse helpers and existing patterns.
5. Prefer explicit null/undefined handling over assertions.
6. Keep functions focused and local.
7. Add comments for non-obvious code, especially when behavior changed.
8. Keep imports/exports tidy and intentional.

## Review posture

- Better to miss than over-flag.
- Skip noisy regex-only complaints.
- Prefer the smallest safe fix.
- Cite the exact file and pattern behind every finding.

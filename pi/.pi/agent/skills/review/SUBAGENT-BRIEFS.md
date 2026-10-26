# Review Subagent Briefs

Use these when delegating review in parallel. Children are review-only and must not edit files.

## Standards review brief

```text
Read the repo's standards documents first, then review the diff.

Inputs:
- Diff command: git diff <base>...HEAD
- Commit list: git log <base>..HEAD --oneline
- Standards sources: <list>

Report every meaningful place where the diff conflicts with a documented standard.
For each finding include:
- file or module
- what is wrong
- source file + rule
- whether it is a hard violation or a judgment call

Skip things tooling already enforces unless the diff suggests tooling is missing or bypassed.
Keep the report under 400 words.
```

## Spec review brief

```text
Read the spec source first, then review the diff.

Inputs:
- Diff command: git diff <base>...HEAD
- Commit list: git log <base>..HEAD --oneline
- Spec source: <issue, PRD, or file>

Report:
- requirements that are missing or partial
- behavior that was not requested
- places where the implementation appears inconsistent with the spec

Quote the relevant spec language for each finding.
If no usable spec source exists, reply exactly: No spec source found.
Keep the report under 400 words.
```

## Max Review brief

```text
Review the diff for high-signal Max-style XBOW review issues.

Read first:
- ~/.pi/agent/skills/xbow-code-reviewer/SKILL.md
- review/MAX-REVIEW-CHECKLIST.md

Inputs:
- Diff command: git diff <base>...HEAD
- Commit list: git log <base>..HEAD --oneline
- Repo context: <why this is or is not an XBOW TypeScript/Node repo>

If the repo is not an XBOW TypeScript/Node codebase, reply exactly: Not applicable.

Otherwise report only meaningful issues, especially around:
- type safety and risky assertions
- null vs undefined
- schema and validation boundaries
- runtime fallbacks that should live in schemas/config
- missed existing helpers or established repo patterns
- over-complex helpers/functions
- missing comments for non-obvious behavior
- import/export organization

For each finding include:
- file or module
- what is wrong
- which Max-style pattern or XBOW standard it conflicts with
- severity: P1 / P2 / P3
- the smallest safe fix

Avoid noisy pattern-matching-only complaints. Keep the report under 400 words.
```

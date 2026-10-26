---
name: to-prd
description: Turn current conversation context, an issue, or a design thread into a durable PRD grounded in the repo's language and architecture. Use when the user wants a scoped feature/refactor spec drafted, saved, or published.
---

# To PRD

Create a durable PRD from the current context.

## Inputs

Use whatever already exists:
- current conversation
- linked issue or PR
- design notes or docs
- relevant code and repo guidance

Do not start with a full interview. Only ask follow-up questions if a missing detail would materially change the PRD.

## Read first

Before drafting, read the most relevant sources:
- `AGENTS.md`, `CLAUDE.md`, `README.md`
- ADRs and architecture notes
- existing issue/spec/docs for the feature
- relevant code paths if the current behavior is unclear

If GitHub is involved, load `github-gh`.

## Drafting rules

Use the repo's domain language.

Include:
- problem statement
- solution from the user's perspective
- user stories
- implementation decisions
- testing decisions
- out of scope
- further notes

Use [PRD-TEMPLATE.md](PRD-TEMPLATE.md).

Prefer durable statements over file-path instructions.
Avoid code snippets unless a compact shape or contract expresses the decision better than prose.

## Before publishing

Show the user either:
- the full PRD, or
- a concise summary plus the destination

If anything important is ambiguous, ask only the minimum targeted questions needed.

## Destination

If the user did not specify where the PRD should go, ask:
- save as a markdown file
- post to the issue tracker
- return in chat only

If publishing to GitHub, confirm the target repo and any labels or metadata before mutating anything.

## Final output

Report:
- PRD title
- destination
- any open questions or explicit assumptions
- next logical step, usually `to-issues` or implementation

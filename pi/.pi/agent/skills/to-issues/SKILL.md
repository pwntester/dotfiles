---
name: to-issues
description: Break a plan, PRD, or spec into small vertical-slice issues that can be picked up independently. Use when the user wants implementation tickets drafted or published from an existing design.
---

# To Issues

Break a plan into independently grabbable vertical slices.

## Source material

Start from one of:
- current conversation
- PRD
- GitHub issue
- spec doc
- design notes

If the source is unclear, ask what document or conversation should be treated as authoritative.

## Read first

Read the relevant repo guidance before drafting:
- `AGENTS.md`, `CLAUDE.md`, `README.md`
- ADRs and architecture notes for the subsystem
- the source PRD/spec in full

If GitHub is involved, load `github-gh`.

## Slicing rules

Prefer **vertical slices**, not horizontal layer-by-layer tasks.

Each slice should:
- deliver a narrow but complete end-to-end behavior
- be demoable or testable on its own
- have clear acceptance criteria
- state dependencies explicitly

Mark each slice as:
- **AFK** — agent can execute without more human input
- **HITL** — human judgment, access, or review is still required

Use [ISSUE-TEMPLATE.md](ISSUE-TEMPLATE.md).

## Workflow

1. Draft a proposed breakdown.
2. Present it as a numbered list with title, type, blockers, and what user stories or requirements it covers.
3. Ask whether granularity, dependencies, and AFK/HITL markings are right.
4. Iterate until approved.
5. Only then publish, if the user wants publication.

## Publishing

If the user wants issues posted to GitHub:
- confirm target repo
- publish blockers first so later issues can reference them
- preserve parent issue or PRD references

If the user does not want publication yet, return the issue drafts in chat or save them to markdown.

## Final output

Report:
- number of issues created or drafted
- dependency order
- any slices that still need human clarification

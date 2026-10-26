---
name: handoff
description: Compact the current session into a handoff document for another Pi session, subagent, or human. Use when work will continue later, switch owners, or move across contexts and you want continuity without rereading the whole thread.
---

# Handoff

Create a concise but durable handoff document.

## When to use

Use this when:
- another session will continue the work
- you are about to switch repos, branches, or owners
- a subagent or human needs the current state quickly
- important reasoning lives mostly in the current chat

## File creation

Create the handoff at a temp path from:

```bash
mktemp -t handoff-XXXXXX.md
```

Read the file before writing it, then write the handoff.

If the user gave a destination path instead, use that instead of `mktemp`.

## Content rules

Use [HANDOFF-TEMPLATE.md](HANDOFF-TEMPLATE.md).

Capture:
- current objective
- what was completed
- key decisions and assumptions
- relevant files, branches, issues, or URLs
- open questions
- exact next steps
- suggested skills for the next session

Do **not** duplicate large artifacts that already exist.
Instead, reference them by path or URL.

Good examples of artifacts to reference instead of duplicating:
- PRDs
- specs
- ADRs
- issue URLs
- commit SHAs
- generated reports

## Scope

Keep it short enough to be useful, detailed enough to avoid rediscovery.
Favor decisions, blockers, and next steps over narrative.

If the user passed extra arguments, treat them as the intended focus of the next session and tailor the handoff around that.

## Final output

Report the handoff path and the most important next step.

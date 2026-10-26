---
name: grill-with-docs
description: Stress-test a plan or architectural change against the current repo, its docs, ADRs, and domain language. Use when the user wants to clarify design, resolve terminology, challenge assumptions, or turn a fuzzy implementation idea into a documented decision.
---

# Grill With Docs

Run a disciplined design interview grounded in the repo.

## Before the first question

Read the most relevant project guidance first:
- `AGENTS.md`, `CLAUDE.md`, or equivalent repo instructions
- `README.md` and feature docs
- ADRs and architecture notes near the area being changed
- Existing specs, issues, or PRDs if the change already has one
- Relevant code paths when a question can be answered from the codebase

Do **not** force a specific documentation layout like `CONTEXT.md`. Use whatever the repo already uses.

If the task depends on GitHub issues or PRs, load the `github-gh` skill.

## Interview loop

Ask questions **one at a time**. For each question:
1. State the question clearly.
2. Give your recommended answer.
3. Explain what decision depends on it.
4. Wait for the user's answer before moving on.

If the answer can be learned by reading code or docs, explore first instead of asking.

## What to challenge

### Terminology
- Reuse the repo's language.
- If the user uses a term inconsistently, call it out immediately.
- Propose a canonical term when the current language is fuzzy or overloaded.

### Assumptions
- Check whether the code matches the user's mental model.
- Surface contradictions explicitly.
- Distinguish current behavior, desired behavior, and inferred behavior.

### Boundaries
- Ask who owns the behavior: module, service, workflow, or caller.
- Ask what should stay stable at the interface and what can move behind it.
- Pressure-test edge cases with concrete scenarios.

### Existing decisions
- Respect ADRs and prior design docs.
- If the change appears to contradict a prior decision, say so.
- Only suggest revisiting an ADR when the current friction is real, not theoretical.

## Documentation behavior

When a decision becomes durable:
- Prefer updating the repo's existing docs inline.
- If no obvious home exists, ask where it should live before creating a new file.
- Create new docs lazily and only when they add lasting value.
- Avoid implementation-level detail in glossary or design docs unless that detail is itself the decision.

Good durable outputs:
- clarified terminology
- decision records
- scope boundaries
- interface expectations
- migration notes
- explicit non-goals

## End state

Finish with:
- decided points
- open questions
- docs updated or proposed
- next implementation steps

The goal is not to brainstorm forever. The goal is to leave the repo and the user with a sharper, more durable design.
---
name: improve-codebase-architecture
description: Find architectural friction and propose focused refactors that increase leverage, locality, and testability. Use when the user wants to improve module boundaries, reduce coupling, or identify where an AI-touched codebase is getting muddy.
---

# Improve Codebase Architecture

Surface architectural friction and propose focused deepening moves.

## Start from the repo's own guidance

Read the most relevant context first:
- `AGENTS.md`, `CLAUDE.md`, and local standards docs
- ADRs and architecture notes
- relevant README files
- existing specs for the subsystem

Use the repo's domain language when describing the system. Do not impose a new glossary unless the repo clearly needs one and the user wants it.

## What to look for

Look for places where the codebase is hard to change or hard to reason about because the architecture is shallow or smeared across callers.

Good signals:
- thin wrappers that add little value
- logic split across many files with no obvious owner
- modules whose interfaces are almost as complex as their implementations
- poor test seams
- repeated orchestration logic in multiple callers
- hidden coupling through shared state or ordering assumptions
- helpers extracted only for testability while the real complexity stays in the caller

Use the deletion test:
- if deleting the module would make complexity disappear, it was probably useless
- if deleting it would force the same complexity to reappear in many callers, it may be earning its keep

## Exploration strategy

Explore the code organically. If subagents are available, you may use them for parallel code mapping, but only after checking available agents first.

Focus on friction you can explain concretely:
- where you got lost
- where a change would require touching too many places
- where tests are awkward because the seam is wrong
- where ownership is unclear

## Present candidates

Present a numbered list of refactor candidates. For each candidate include:
- **Area** — files or modules involved
- **Problem** — what friction exists now
- **Deepening move** — what would be consolidated, hidden, or re-owned
- **Benefits** — leverage, locality, and testability gains
- **Risk** — migration risk, coupling risk, or ADR conflict

Do **not** jump straight into implementation. Ask the user which candidate to explore.

## Deepening conversation

Once the user picks a candidate:
- grill the design one decision at a time
- define the stable interface
- identify what should move behind that interface
- explain how tests would improve
- outline an incremental migration plan

If the repo has an obvious place for architecture docs or ADRs, update them only when the decision is durable and the user wants it recorded.

## Rules

- Prefer focused refactors over grand rewrites.
- Prefer deleting or consolidating code over adding new layers.
- Respect existing ADRs unless the current pain justifies reopening them.
- Tie every proposal to actual maintenance pain, not abstract elegance.
- Use domain language for the behavior and architectural language for the shape.

The goal is not more abstraction. The goal is a codebase that is easier to navigate, safer to change, and easier to test.
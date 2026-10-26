---
name: review
description: Review branches, PRs, diffs, and implementations across multiple evidence-backed axes, or diagnose bugs and regressions with a disciplined feedback loop. Use when the user wants review, audit, debugging, regression analysis, or validation against standards/specs.
---

# Review

This skill merges the old `review` and `diagnose` skills.

Choose one mode up front:
- **Review mode** — audit a branch, PR, or diff.
- **Diagnose mode** — debug something broken, flaky, slow, or regressed.
- If the user wants both, **diagnose first** until you understand the failure, then **review the resulting diff**.

If the task is ambiguous:
- broken behavior, errors, regressions, flakiness, or perf complaints → **Diagnose mode**
- branch / PR / diff / “please review” / “did this implement the spec?” → **Review mode**

---

## Review mode

Keep the axes separate all the way through.

### Review axes

1. **Standards** — does the change follow the repo's documented standards?
2. **Spec** — does the change implement the intended behavior from the issue, PRD, or spec?
3. **Max Review** — on XBOW TypeScript/Node work, does the change violate Max-style high-signal review patterns?

### 1. Pin the comparison base

If the user did not provide a fixed point, ask for one.

Use:
- `git diff <base>...HEAD`
- `git log <base>..HEAD --oneline`

Prefer the three-dot diff so the review is against the merge base, not every change since divergence.

### 2. Gather sources before judging

#### Spec sources
Look in this order:
1. the user's explicit issue, PRD, or spec reference
2. issue references in commit messages
3. matching docs under `docs/`, `specs/`, `.scratch/`, or similar
4. GitHub issue or PR context, if relevant

If GitHub is involved, load `github-gh`.

If no spec exists, say so explicitly. Do not invent one.

#### Standards sources
Read the repo's actual standards before reviewing:
- `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`
- relevant `README.md` files
- ADRs and architecture docs
- lint, formatter, and typechecker config
- any local style guides

Do not waste time re-checking things tooling already enforces unless the diff suggests tooling is missing or bypassed.

#### Max Review sources
For XBOW TypeScript/Node repos, also read:
- `~/.pi/agent/skills/xbow-code-reviewer/SKILL.md`
- [MAX-REVIEW-CHECKLIST.md](MAX-REVIEW-CHECKLIST.md)

If the repo is clearly not an XBOW TypeScript/Node codebase, mark the Max Review axis as `Not applicable.`

### 3. Run one subagent per review axis, then synthesize

Prefer parallel fresh-context reviewers with the `subagent` tool.

Rules:
- First inspect available agents with `subagent { action: "list" }`.
- Use only executable agents.
- Spawn **exactly one review subagent per enabled axis**.
- Use **fresh context** for adversarial review.
- Children are **review-only**. They must not edit files.
- Reuse the briefs in [SUBAGENT-BRIEFS.md](SUBAGENT-BRIEFS.md).
- The parent session owns synthesis. Children should not combine each other.

Recommended pattern:
- standards reviewer
- spec reviewer
- max-review reviewer

Canonical shape:

```typescript
subagent({
  tasks: [
    { agent: "reviewer", task: "<standards brief>", output: false },
    { agent: "reviewer", task: "<spec brief>", output: false },
    { agent: "reviewer", task: "<max-review brief>", output: false }
  ],
  concurrency: 3,
  context: "fresh"
})
```

If no suitable review agent exists, do the same three passes yourself and keep the axes separate.

### 4. Synthesize after the fan-out

Combine the axis results yourself.

Synthesis rules:
- deduplicate overlapping findings, but preserve which axes found them
- if one issue shows up in multiple axes, report it once and cite all relevant sources
- keep standards, spec, and max-review findings logically separate even if summarized together later
- say plainly when an axis has no material findings
- skip nits unless they matter
- prefer concrete examples over generic complaints

Use [OUTPUT-TEMPLATE.md](OUTPUT-TEMPLATE.md) for the final report structure.

### Review rules

- Cite the source document for every finding.
- A change can pass one axis and fail another. Preserve that distinction.
- If there is no spec, say `No spec source found.`
- If Max Review does not apply, say `Not applicable.`
- If the diff is good, say that plainly.

---

## Diagnose mode

A debugging discipline for hard bugs, flaky behavior, and performance regressions.

### Core rule

Do not jump to a fix before you have a feedback loop you trust.

Use repo-native mechanisms first:
- failing test
- narrow CLI invocation
- HTTP script against a local service
- minimal reproduction harness
- differential script comparing old vs new behavior
- `git bisect` harness when a regression window exists

If none of these work, say so clearly and ask for the missing artifact, environment, or permission needed to proceed.

### Phase 1 — Build the feedback loop

Spend disproportionate effort here.

A good loop is:
- fast
- deterministic
- runnable by the agent
- specific to the actual symptom

Improve the loop until it is sharp enough to debug against.

For flaky bugs, raise the reproduction rate. A 50% repro is usable. A 1% repro usually is not.

### Phase 2 — Reproduce

Confirm that the loop reproduces the user's actual complaint, not a nearby failure.

Capture the symptom precisely:
- error text
- wrong output
- timing delta
- missing side effect
- unexpected state transition

### Phase 3 — Generate hypotheses

Before testing, produce **3–5 ranked hypotheses**.

Each hypothesis must be falsifiable:
- If X is the cause, then changing Y should make the bug disappear or get worse.

Show the ranked list to the user before you test, unless they are clearly AFK and speed matters more.

### Phase 4 — Instrument

Map each probe to a hypothesis.

Prefer:
1. debugger / REPL inspection
2. targeted logging
3. tiny temporary assertions or counters

Never scatter random logs everywhere.

Tag every temporary debug log with a unique marker such as `[DEBUG-3f2a]` so cleanup is easy.

For performance work, measure first. Use timing harnesses, profilers, or query plans before changing code.

### Phase 5 — Fix and lock it down

If there is a correct seam, write the regression test before the fix:
1. turn the repro into a failing test
2. watch it fail
3. apply the fix
4. watch it pass
5. rerun the original feedback loop

If there is **no good seam**, say so explicitly. That is an architecture finding, not a reason to fake confidence.

### Phase 6 — Cleanup

Before declaring success:
- rerun the original loop
- confirm the regression test passes, or document why no good seam exists
- remove `[DEBUG-...]` instrumentation
- remove throwaway harnesses unless the user wants to keep them
- state which hypothesis turned out correct

### Diagnose rules

- Use `read` for code and logs where possible.
- Use `bash` for search, test runs, and reproducible scripts.
- Use `edit` or `write` for temporary harnesses and regression tests.
- If you fixed code that meaningfully changed behavior, run **Review mode** on the resulting diff when the user asked for review or validation.

The bug is not fixed when the code looks right. It is fixed when the feedback loop says so.

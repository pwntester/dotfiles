# Review Output Template

```markdown
## Standards
- Finding with file/module, violated rule, and why it matters
- Mark judgment calls clearly

## Spec
- Missing or partial requirement, with quoted source
- Scope creep or incorrect behavior, with quoted source
- If no usable source exists: No spec source found.

## Max Review
- High-signal Max-style or XBOW-specific review findings
- Include severity (P1 / P2 / P3) and the smallest safe fix
- If not relevant: Not applicable.

## Combined Summary
- Standards: <N> findings
- Spec: <N> findings
- Max Review: <N> findings or Not applicable
- Cross-axis duplicates collapsed: <N>
- Highest-severity issue: <one line>
```

## Rules

- Keep the three axes separate.
- Cite the source for every finding.
- Skip trivia and tooling-only noise.
- If there are no findings on an axis, say `No material findings.`
- If the same issue appears on multiple axes, report it once and list all applicable axes/sources.

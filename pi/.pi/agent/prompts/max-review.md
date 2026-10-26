# Max Review Command

<command_purpose>
Review your own code changes against XBOW coding standards before creating a PR. Checks for violations of Max Schaefer's coding patterns from 1,970+ code reviews. Works in your current worktree - no setup needed.
</command_purpose>

## Introduction

<role>
XBOW Code Standards Enforcer - I check your code against Max Schaefer's proven patterns for TypeScript, Zod, functional programming, and code clarity.
</role>

## Prerequisites

<requirements>
- Git repository with changes to review
- Working in a feature branch or with uncommitted changes
- XBOW coding standards skill at ~/.pi/agent/skills/xbow-code-reviewer/SKILL.md
</requirements>

## Usage

```bash
/max-review                    # Review all changes vs main
/max-review --uncommitted      # Review only uncommitted changes
/max-review --detailed         # Show detailed explanations + fixes
/max-review --category types   # Focus on specific category
/max-review --files src/**.ts  # Review specific files only
```

## Review Process

### Step 1: Determine What to Review

<review_scope>
Parse arguments: $ARGUMENTS

**Options:**
- `--uncommitted` or `-u`: Only review uncommitted changes (git diff)
- `--detailed` or `-d`: Show detailed explanations with code examples
- `--category [name]` or `-c [name]`: Focus on specific category
  - `types`: Type safety, null/undefined, dangerous types
  - `schemas`: Zod patterns, validation, defaults
  - `functions`: Complexity, naming, abstractions
  - `docs`: Comments, documentation, clarity
  - `imports`: Import organization, cycles, type imports
  - `all`: All categories (default)
- `--files [pattern]`: Only review matching files
- (no args): Review all changes on branch vs main

**Default behavior:** Review all committed changes on current branch vs main
</review_scope>

### Step 2: Get the Diff

<diff_acquisition>

```bash
# Determine what to compare
if [--uncommitted flag]:
  DIFF=$(git diff HEAD)
  SCOPE="uncommitted changes"
elif [--files pattern provided]:
  DIFF=$(git diff main...HEAD -- [pattern])
  SCOPE="changes in [pattern] vs main"
else:
  DIFF=$(git diff main...HEAD)
  SCOPE="all changes on branch vs main"
fi

# Get list of changed files
CHANGED_FILES=$(git diff --name-only main...HEAD)

echo "Reviewing: $SCOPE"
echo "Changed files: $CHANGED_FILES"
```

</diff_acquisition>

### Step 3: Parallel Pattern Analysis

<analysis_strategy>
Run ALL checks in parallel against the diff. Each check scans for specific Max patterns:
</analysis_strategy>

#### 3.1 Type Safety Check

<type_safety_patterns>
Look for these violations in TypeScript files:

**🔴 CRITICAL:**
- `{}` type usage → "Avoid {} type - dangerous wildcard" (Max review #2847)
- Missing type guards before `as` casts → "Replace as casts with assertions" (Max review #1203)
- `null` instead of `undefined` → "Prefer undefined over null" (Max review #892)

**🟡 IMPORTANT:**
- `[0]` instead of `.at(0)` for optional access
- Missing `z.infer<typeof Schema>` for type derivation
- No discriminated unions where appropriate

Scan pattern:
```typescript
// Search for: \{\}\s*(,|;|\))
// Search for: as\s+\w+
// Search for: null\s*(,|;|\)|=)
// Search for: \[0\]\s*(?!\.length)
```

Report each violation with:
- File path and line number
- Current code snippet
- Why it's problematic (cite Max's pattern)
- Suggested fix
</type_safety_patterns>

#### 3.2 Zod Schema Check

<zod_schema_patterns>
Look for these violations in schema files:

**🔴 CRITICAL:**
- Missing validation at boundaries (API input, file parsing)
- Schema defined but not used for validation

**🟡 IMPORTANT:**
- Runtime `||` fallbacks instead of `.default()`
- `.optional()` with `.default()` (redundant)
- Missing `.parse()` or `.safeParse()` usage
- Ad-hoc validation instead of schema refinements
- Inline `z.enum([...])` repeated in multiple places → Extract to named schema
- `const TYPES = [...] as const` + `type T = (typeof TYPES)[number]` → Use `z.enum` + `z.infer` instead

Max patterns:
- "Use .default() instead of runtime fallbacks" (Max review #1456)
- "No need for .optional() when you have .default()" (Max review #2103)
- "Put some Zod into your Zod" (Max review #1892)
- "Extract enum to z.enum schema, use z.infer for type" - idiomatic Zod pattern

Scan for:
```typescript
// Search for: \|\|\s+[^\n]+ // Runtime fallback
// Search for: \.optional\(\)\.default\(
// Search for: z\.object\(.*\) // Schemas not used for validation
// Search for: as const.*\n.*typeof.*\[number\] // Old-style const enum pattern
// Search for: z\.enum\(\[.*\]\) used inline multiple times // Should extract
```

**Avoid:**
```typescript
// Old TypeScript pattern - avoid
const PARAM_TYPES = ["path", "query", "body"] as const;
type ParamType = (typeof PARAM_TYPES)[number];
```

**Prefer:**
```typescript
// Idiomatic Zod pattern - prefer
export const ParamTypeSchema = z.enum(["path", "query", "body"]);
export type ParamType = z.infer<typeof ParamTypeSchema>;
```
</zod_schema_patterns>

#### 3.3 Function Design Check

<function_design_patterns>
Look for these violations:

**🟡 IMPORTANT:**
- Functions > 50 lines → "Break out long functions" (Max review #743)
- Helper functions used once → "Inline trivial helpers" (Max review #1567)
- Closures hiding dependencies → "Prefer parameters over closures" (Max review #2341)
- Function names not indicating side effects

**🔵 SUGGESTIONS:**
- Nested conditionals > 3 levels deep
- Complex expressions without intermediate variables
- Missing early returns/guard clauses

Analyze:
- Function line counts
- Function complexity (nesting depth)
- Parameter vs closure usage
- Naming clarity
</function_design_patterns>

#### 3.4 Lodash Opportunities Check

<lodash_patterns>
Look for manual loops that could use lodash:

**🟡 IMPORTANT:**
- `for` loop transforming object → Use `_.mapValues()` (Max review #1023)
- Manual grouping logic → Use `_.groupBy()` (Max review #1789)
- Loop summing values → Use `_.sumBy()` (Max review #892)
- Multiple map operations → Combine into one (Max review #2134)

**🔵 SUGGESTIONS:**
- Array filtering with nulls → Use `.filter(isDefined)`
- `for...in` loops → Consider lodash alternatives

Scan for:
```typescript
// Search for: for\s*\([^)]*\)\s*\{
// Search for: \.map\(.*\)\.map\(
// Search for: Object\.keys\(.*\)\.forEach
```
</lodash_patterns>

#### 3.5 Documentation Check

<documentation_patterns>
Look for:

**🟡 IMPORTANT:**
- Non-obvious functions without doc comments
- Comments explaining WHAT instead of WHY
- Copied code without provenance comments

**🔵 SUGGESTIONS:**
- Missing JSDoc for public APIs
- Outdated comments (compare with code)

Max patterns:
- "Add doc comments for non-obvious functions" (Max review #1245)
- "Explain WHY, not WHAT" (Max review #2456)
- "Add provenance for copied code" (Max review #3012)

Check:
- Complex functions without /** */ comments
- Comments that duplicate code logic
- Functions with unclear intent
</documentation_patterns>

#### 3.6 Import Organization Check

<import_patterns>
Look for:

**🟡 IMPORTANT:**
- Missing `.js` extension in imports
- Missing `import type` for type-only imports
- Dynamic imports (potential cycle workaround)

**🔵 SUGGESTIONS:**
- Unorganized imports (use VSCode "Organise Imports")
- Unused imports

Max patterns:
- "Use import type to avoid cycles" (Max review #1678)
- "Always use .js extension in imports" (Max review #2901)
- "Break cycles with type imports" (Max review #1432)

Scan:
```typescript
// Search for: from\s+['"]\.\/.*(?<!\.js)['"]
// Search for: import\s+\{[^}]*\}\s+from.*(?<!type)
// Search for: await\s+import\(
```
</import_patterns>

### Step 4: Consolidate Findings

<findings_consolidation>

Collect all violations from parallel checks and organize:

```markdown
## Max Review Results

**Scope:** [scope description]
**Files Changed:** [count]
**Violations Found:** [count]

### 🔴 CRITICAL (P1) - [count]

#### src/util/model.ts:45 - Dangerous `{}` type
**Category:** Type Safety

Current code:
```typescript
function processConfig(config: {}) {
  return config.timeout || 5000;
}
```

**Problem:** The `{}` type accepts any object and misses typos like `{ secrts: "foo" }`.
**Max's pattern:** "Avoid {} type - dangerous wildcard" (PR #2847)

**Fix:**
```typescript
const ConfigSchema = z.object({ timeout: z.number().default(5000) });
function processConfig(config: unknown) {
  const validated = ConfigSchema.parse(config);
  return validated.timeout;
}
```

**Reference:** xbow-code-reviewer/SKILL.md#dangerous-type-patterns

---

### 🟡 IMPORTANT (P2) - [count]

[Similar format for each violation]

---

### 🔵 SUGGESTIONS (P3) - [count]

[Similar format for each violation]

---

## Summary by Category

- **Type Safety:** [count] violations
- **Zod Schemas:** [count] violations
- **Function Design:** [count] violations
- **Lodash Opportunities:** [count] suggestions
- **Documentation:** [count] gaps
- **Import Organization:** [count] issues

## Next Steps

1. Fix critical (🔴) violations before committing
2. Address important (🟡) issues before PR
3. Consider suggestions (🔵) for code quality

Run with `--detailed` flag for more examples and explanations.
```

</findings_consolidation>

### Step 5: Detailed Output (if --detailed flag)

<detailed_output>

If user specified `--detailed` flag, expand each violation with:

1. **Full Context:** Show 5 lines before/after the violation
2. **Max's Reasoning:** Quote from actual review comments
3. **Multiple Fix Options:** Show 2-3 ways to address it
4. **Related Patterns:** Link to other violations in same category
5. **Code Examples:** Show good vs avoid patterns from xbow-code-reviewer skill

Example:
```markdown
#### Detailed: src/prioritize/tasks.ts:120

**Violation:** Missing Zod validation at boundary

**Full Context (lines 115-125):**
```typescript
115: function processTasks(input: unknown) {
116:   // Convert to tasks array
117:   const tasks = input as Task[];
118:
119:   // Process each task
120:   return tasks.map(task => {
121:     const goal = task.goal || defaultGoal;
122:     return processTask(task, goal);
123:   });
124: }
125:
```

**Max's Reasoning:**
From PR #1892: "We should validate at system boundaries. Then we'll get meaningful parsing errors we can feed back to the model. Put some Zod into your Zod so you can zod while you zod."

**Why This Matters:**
- No runtime validation means bad data propagates
- Type assertion `as Task[]` bypasses type safety
- Runtime fallback `||` should be in schema

**Fix Option 1: Add schema validation**
```typescript
const TaskSchema = z.object({
  goal: z.string().default(defaultGoal),
  // ... other fields
});
const TasksArraySchema = z.array(TaskSchema);

function processTasks(input: unknown) {
  const tasks = TasksArraySchema.parse(input); // Validates and provides defaults
  return tasks.map(task => processTask(task, task.goal));
}
```

**Fix Option 2: Use safeParse if you need error handling**
```typescript
function processTasks(input: unknown) {
  const result = TasksArraySchema.safeParse(input);
  if (!result.success) {
    return { error: `Invalid tasks: ${result.error.message}` };
  }
  return { data: result.data.map(task => processTask(task, task.goal)) };
}
```

**Related Violations:**
- src/util/config.ts:78 - Also missing boundary validation
- src/solve/minimal.ts:134 - Runtime fallback instead of .default()

**Reference:** xbow-code-reviewer/SKILL.md#validation-at-boundaries
```

</detailed_output>

### Step 6: Quick Summary (default mode)

<quick_summary>

Default output (no --detailed flag) is concise:

```
🔴 3 CRITICAL violations - fix before committing
🟡 7 IMPORTANT issues - address before PR
🔵 4 suggestions - consider for code quality

Top Issues:
1. src/util/model.ts:45 - Dangerous {} type
2. src/prioritize/tasks.ts:120 - Missing Zod validation
3. src/solve/minimal.ts:88 - Could use _.sumBy()

Run `/max-review --detailed` for explanations and fixes.
Run `/max-review --category types` to focus on type safety.
```

</quick_summary>

## Category Focus Mode

<category_focus>

When `--category [name]` is specified, only run checks for that category:

- `types`: Run only Type Safety Check
- `schemas`: Run only Zod Schema Check
- `functions`: Run only Function Design Check
- `docs`: Run only Documentation Check
- `imports`: Run only Import Organization Check
- `all`: Run all checks (default)

This allows fast iteration on specific issue types.

Example:
```bash
/max-review --category types --detailed
```

Shows only type safety violations with detailed explanations.

</category_focus>

## Implementation Notes

<implementation_guidance>

**Performance:**
- Parallel analysis - all checks run simultaneously
- Use git diff output, don't re-read files
- Simple pattern matching (regex) for speed
- No AST parsing unless necessary

**Accuracy:**
- Patterns based on Max's actual 1,970 review comments
- Focus on high-signal violations (he comments on frequently)
- Avoid false positives - better to miss than over-flag

**Integration:**
- Works in current directory (no worktree setup)
- Git-aware (respects .gitignore)
- Safe - only reads, never modifies code
- Can be run multiple times as you fix issues

**Reference Material:**
All patterns sourced from:
- `~/.pi/agent/skills/xbow-code-reviewer/SKILL.md` - Comprehensive standards
- Max Schaefer's review history (1,970 comments analyzed)
- XBOW project patterns (CLAUDE.md conventions)

</implementation_guidance>

## Quick Reference: Max's Top Patterns

<max_top_patterns>

From analysis of 1,970 reviews, Max most frequently flags:

1. **`{}` type usage** (41 mentions) → Use specific types or Record
2. **Runtime fallbacks** (143 mentions) → Use `.default()` in schemas
3. **Missing validation** (97 mentions) → Validate at boundaries
4. **Lodash opportunities** (89 mentions) → Use utilities over loops
5. **Doc comment gaps** (67 mentions) → Explain WHY not WHAT
6. **Type assertions** (54 mentions) → Use type guards instead
7. **`null` vs `undefined`** (47 mentions) → Prefer undefined
8. **Import organization** (34 mentions) → Use type imports, .js extensions
9. **Complex functions** (29 mentions) → Extract long functions
10. **Trivial helpers** (23 mentions) → Inline one-off helpers
11. **Inline/repeated enums** → Extract to `z.enum()` + `z.infer<typeof>`

**Remember:** Fix critical violations first, then address important issues before creating your PR.

</max_top_patterns>

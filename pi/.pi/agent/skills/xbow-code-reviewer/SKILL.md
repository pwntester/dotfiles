---
name: xbow-code-reviewer
description: Comprehensive TypeScript/Node.js coding standards for XBOW projects, incorporating modern patterns and senior developer guidance from 1,970+ code reviews
---

# XBOW Code Reviewer

Comprehensive coding standards for XBOW TypeScript and Node.js projects. This guide incorporates modern TypeScript best practices, team patterns, and insights from extensive code review feedback.

## How to obtain the diff for review

Always use `git diff main...HEAD` (three-dot) to get the changes. This shows only the commits introduced by the current branch, excluding merge commits that pulled in main. Never use `git diff main..HEAD` (two-dot) or `git diff HEAD~N` as those include unrelated changes on branches with merge commits.

## Core TypeScript Patterns

### Type-Safe Array Access
- **Use `.at(0)` instead of `[0]`** for array access when the result may be undefined
- `.at(0)` makes the type explicitly reflect that the result is `T | undefined`
- This provides better type safety and makes optional access explicit

```typescript
// Good
const first = array.at(0);  // Type: T | undefined

// Avoid
const first = array[0];  // Type: T (incorrect when array might be empty)
```

### Null vs Undefined
- **Prefer `undefined` over `null`** - it's more idiomatic in TypeScript
- Use optional properties (`prop?: Type`) which default to `undefined`
- Avoid mixing `null` and `undefined` - pick one convention

```typescript
// Good
function getUser(id: string): User | undefined {
  return users.find(u => u.id === id);
}

// Avoid
function getUser(id: string): User | null {
  return users.find(u => u.id === id) || null;
}
```

### Optional Chaining and Nullish Coalescing
- Use **optional chaining (`?.`)** to safely access nested properties
- Use **nullish coalescing (`??`)** to provide default values
- These operators handle `null` and `undefined` gracefully

```typescript
// Good
const name = user?.profile?.name ?? 'Anonymous';

// Avoid
const name = user && user.profile && user.profile.name
  ? user.profile.name
  : 'Anonymous';
```

### Dangerous Type Patterns to Avoid

**Never use `{}` type:**
```typescript
// DANGEROUS - accepts any object, misses typos
function processConfig(config: {}) {
  // No error on: processConfig({ secrts: "foo" })
}

// Good - use specific types or Record
function processConfig(config: Record<string, unknown>) {
  // ...
}
```

### Type Derivation and Inference

**Use `z.infer` for types from Zod schemas:**
```typescript
// Good - single source of truth
const UserSchema = z.object({
  name: z.string(),
  age: z.number()
});
type User = z.infer<typeof UserSchema>;

// Avoid - duplicated type definitions
const UserSchema = z.object({
  name: z.string(),
  age: z.number()
});
type User = { name: string; age: number };
```

### Type Assertions and Narrowing

**Replace `as` casts with type guards:**
```typescript
// Avoid
const value = data as MyType;

// Good - use assertions with validation
import { assert } from 'node:assert';
assert(MyTypeSchema.safeParse(data).success);
const value = data;

// Good - use type guard functions
function isMyType(value: unknown): value is MyType {
  return MyTypeSchema.safeParse(value).success;
}
if (isMyType(data)) {
  // data is now MyType
}

// Good - use helper functions for common checks
function isAmong<T>(value: T, options: T[]): boolean {
  return options.includes(value);
}
```

### Discriminated Unions

**Use discriminated unions for type checking:**
```typescript
// Good - type checker can narrow based on 'type' field
type Result =
  | { type: 'success'; data: string }
  | { type: 'error'; error: Error };

const ResultSchema = z.discriminatedUnion('type', [
  z.object({ type: z.literal('success'), data: z.string() }),
  z.object({ type: z.literal('error'), error: z.instanceof(Error) })
]);

// Type checker helps you
function handleResult(result: Result) {
  if (result.type === 'success') {
    console.log(result.data); // ✓ TypeScript knows this is safe
  } else {
    console.error(result.error); // ✓ TypeScript knows this is safe
  }
}
```

### Leverage Type System
- Make invalid states unrepresentable through better typing
- Use union types, discriminated unions, and branded types
- Avoid `any` - use `unknown` and type guards instead

```typescript
// Good - branded types for domain concepts
type UserId = string & { readonly __brand: 'UserId' };
type Email = string & { readonly __brand: 'Email' };

function createUserId(id: string): UserId {
  return id as UserId;
}

// Good - use satisfies for type checking without widening
const config = {
  host: 'localhost',
  port: 3000
} satisfies Config;
```

## Zod Schema Patterns

### Schema-First Design

**Use `.default()` instead of runtime fallbacks:**
```typescript
// Good - enforced at schema level
const ConfigSchema = z.object({
  timeout: z.number().default(5000),
  retries: z.number().default(3)
});

// Avoid - ad-hoc runtime checks
const config = parseConfig();
const timeout = config.timeout || 5000;
const retries = config.retries || 3;
```

**Use `.optional()` with `.default()` appropriately:**
```typescript
// Good - no need for .optional() when you have .default()
const schema = z.object({
  name: z.string().default('Anonymous')
});

// Only use .optional() when absence is meaningful
const schema = z.object({
  name: z.string().optional() // undefined means "not provided"
});
```

### Validation at Boundaries

**Validate user input with meaningful errors:**
```typescript
// Good - validation errors are actionable
function processInput(raw: unknown) {
  const result = InputSchema.safeParse(raw);
  if (!result.success) {
    return { error: `Invalid input: ${result.error.message}` };
  }
  return processValidated(result.data);
}

// Since we have a catch block, simplify with .parse()
function processInput(raw: unknown) {
  try {
    const validated = InputSchema.parse(raw);
    return processValidated(validated);
  } catch (error) {
    return { error: `Invalid input: ${errorToString(error)}` };
  }
}
```

### Schema Best Practices

- Validate at system boundaries (user input, external APIs, file parsing)
- Use `.transform()` carefully - it's easy to fall into traps
- Put validation in the schema rather than ad-hoc checks: "put some Zod into your Zod"
- Use `.safeParse()` when you need to handle errors, `.parse()` when you can throw

```typescript
// Good - validation in schema
const PositiveNumberSchema = z.number().refine(n => n > 0, {
  message: "Number must be positive"
});

// Avoid - ad-hoc validation after parsing
const value = z.number().parse(input);
if (value <= 0) throw new Error("Number must be positive");
```

## Functional Programming

### Functional Utilities Over Explicit Checks
- Prefer functional utilities over explicit null checks and loops
- Use built-in array methods for transformations
- Avoid unnecessary intermediate variables

```typescript
// Good
const names = users.map(u => u.name).filter(name => name.length > 0);

// Avoid
const names = [];
for (const user of users) {
  if (user.name !== undefined && user.name.length > 0) {
    names.push(user.name);
  }
}
```

### Lodash Utility Patterns

XBOW projects commonly use lodash for object/array operations:

```typescript
import _ from 'lodash';

// Object transformations
const doubled = _.mapValues(scores, score => score * 2);

// Grouping
const byCategory = _.groupBy(items, item => item.category);

// Summations
const total = _.sumBy(items, item => item.price);

// Array operations
const filtered = _.without(items, 'exclude1', 'exclude2');
const cleaned = _.omitBy(obj, _.isNil);

// Emptiness checks
if (_.isEmpty(collection)) {
  // handle empty
}
```

### Chaining Operations

**Combine multiple transformations:**
```typescript
// Good - chain operations
const result = data
  .filter(isDefined)
  .map(item => item.value)
  .filter(value => value > 0);

// Avoid - multiple passes
const nonNull = data.filter(isDefined);
const values = nonNull.map(item => item.value);
const positive = values.filter(value => value > 0);
```

**Combine multiple maps when possible:**
```typescript
// Good - single pass
const result = items.map(item => ({
  id: item.id,
  name: item.name.toUpperCase(),
  score: item.score * 2
}));

// Avoid - multiple passes
const result = items
  .map(item => ({ ...item, name: item.name.toUpperCase() }))
  .map(item => ({ ...item, score: item.score * 2 }));
```

### Performance Considerations

**Use appropriate data structures:**
```typescript
// Good - Set for O(1) lookups when needed
const validIds = new Set(['id1', 'id2', 'id3']);
if (validIds.has(checkId)) { /*...*/ }

// Avoid Set when only iterating - array is simpler
const items = new Set([1, 2, 3]); // Unnecessary complexity
for (const item of items) { /*...*/ } // Just use array
```

**Consider scalability of nested loops:**
```typescript
// Be aware of complexity
for (const outer of largeList) {
  for (const inner of anotherLargeList) {
    // O(n²) - is this acceptable for your data size?
  }
}
```

### Destructuring with Defaults
- Use destructuring with default values to handle undefined values
- Support cascading defaults in destructuring to chain fallback values

```typescript
// Good
const { foo = defaultValue } = obj;
const { a = 0, b = a } = obj;  // b defaults to a if not provided

// Avoid
const foo = obj.foo !== undefined ? obj.foo : defaultValue;
```

### Eliminate Unnecessary Complexity
- Eliminate unnecessary intermediate variables and explicit undefined checks
- Let defaults and type coercion handle edge cases
- Trust TypeScript's type system to catch errors

## Code Design

### Function Design & Decomposition

**Single Responsibility Principle:**
```typescript
// Good - clear, focused function
function calculateTotal(items: Item[]): number {
  return _.sumBy(items, item => item.price);
}

// Avoid - function that doesn't "pull its weight"
function getTotal(items: Item[]): number {
  return _.sumBy(items, item => item.price); // Just inline this
}
```

**Break out long functions:**
```typescript
// Avoid - long function doing many things
function processOrder(order: Order) {
  // 50 lines of validation
  // 30 lines of calculations
  // 40 lines of side effects
}

// Good - extract into smaller pieces
function processOrder(order: Order) {
  const validated = validateOrder(order);
  const totals = calculateTotals(validated);
  return saveOrder(validated, totals);
}
```

**Prefer parameters over closures:**
```typescript
// Good - explicit dependencies
function processItem(item: Item, config: Config, logger: Logger) {
  logger.info(`Processing ${item.id}`);
  // ...
}

// Avoid - hidden dependencies in closure
function makeProcessor(config: Config, logger: Logger) {
  return (item: Item) => {
    logger.info(`Processing ${item.id}`);
    // Dependencies are hidden from signature
  };
}
```

**Name functions to indicate side effects:**
```typescript
// Good - clear that this modifies state
function updateCoverageGoals(goals: CoverageGoals, endpoint: string) {
  goals[endpoint] = { investigated: 1 };
}

// Confusing - sounds pure but has side effect
function coverageGoals(goals: CoverageGoals, endpoint: string) {
  goals[endpoint] = { investigated: 1 };
}
```

### Async/Await Patterns

**Use async/await when needed, avoid when not:**
```typescript
// Good - truly async operation
async function fetchData() {
  const response = await fetch(url);
  return response.json();
}

// Avoid - unnecessary async/await
async function transform(data: Data) {
  return { ...data, processed: true }; // No await needed
}

// Good - no async needed
function transform(data: Data) {
  return { ...data, processed: true };
}
```

**Modern timers API:**
```typescript
// Good - clean, promise-based
import { setTimeout } from 'node:timers/promises';

async function retry() {
  await setTimeout(1000);
  return doOperation();
}

// Avoid - callback-based setTimeout
async function retry() {
  await new Promise(resolve => setTimeout(resolve, 1000));
  return doOperation();
}
```

**Consider AsyncDisposable for cleanup:**
```typescript
// Good - automatic cleanup
async function processWithResource() {
  await using resource = await acquireResource();
  return process(resource);
  // resource automatically cleaned up
}
```

**Encapsulate side effects:**
```typescript
// Good - side effects are clear and contained
async function saveAndNotify(data: Data) {
  await saveToDatabase(data);
  await sendNotification(data);
}

// Avoid - hidden side effects scattered throughout
async function process(data: Data) {
  const result = transform(data);
  await db.save(result); // Hidden side effect
  await notify(result);  // Hidden side effect
  return result;
}
```

### Error Handling & Validation

**Use assertions for validation:**
```typescript
import { assert } from 'node:assert';

// Good - clear error messages at function start
function processUser(data: unknown) {
  assert(typeof data === 'object' && data !== null, 'Data must be object');
  assert('id' in data, 'Missing required field: id');
  assert('name' in data, 'Missing required field: name');

  // Now safely process
  return handleUser(data as User);
}
```

**Guard clauses and early returns:**
```typescript
// Good - guard whole blocks early
function process(data: Data) {
  if (data.url === undefined) {
    return handleMissingUrl();
  }

  // Main logic with data.url available
  const parsed = parseUrl(data.url);
  return handleParsed(parsed);
}

// Avoid - deep nesting
function process(data: Data) {
  if (data.url !== undefined) {
    const parsed = parseUrl(data.url);
    if (parsed) {
      return handleParsed(parsed);
    }
  }
  return handleMissingUrl();
}
```

**Use error helpers for consistency:**
```typescript
// Good - consistent error formatting
import { errorToString, prettifyError } from './utils';

try {
  await riskyOperation();
} catch (error) {
  logger.error(prettifyError(error));
  return { error: errorToString(error) };
}
```

**Result types for expected errors:**
```typescript
// Good - expected errors in type system
type Result<T, E> = { ok: true; value: T } | { ok: false; error: E };

function parseConfig(input: string): Result<Config, string> {
  try {
    return { ok: true, value: JSON.parse(input) };
  } catch {
    return { ok: false, error: 'Invalid JSON' };
  }
}

// Avoid - throwing for expected errors
function parseConfig(input: string): Config {
  return JSON.parse(input); // Throws on bad input
}
```

**Validate at function entry:**
```typescript
// Good - check edge cases upfront
function divide(a: number, b: number): number {
  assert(b !== 0, 'Division by zero');
  assert(Number.isFinite(a) && Number.isFinite(b), 'Inputs must be finite');
  return a / b;
}
```

### Code Organization & Structure

**Group related code together:**
```typescript
// Good - keep schemas and migrations together
// userSchema.ts
export const UserSchema = z.object({ /*...*/ });
export const UserSchemaV1ToV2 = (old: UserV1) => { /*...*/ };
export const UserSchemaV2ToV3 = (old: UserV2) => { /*...*/ };

// Avoid - schemas in one file, migrations in another
// schemas.ts
export const UserSchema = z.object({ /*...*/ });
// migrations.ts
export const UserSchemaV1ToV2 = (old: UserV1) => { /*...*/ };
```

**Use existing utilities, don't reimplement:**
```typescript
// Good - use existing helper
import { existingHelper } from './utils';
const result = existingHelper(data);

// Avoid - reimplementing existing functionality
function myHelper(data: Data) {
  // Same logic as existingHelper
}
```

**Break up complex expressions:**
```typescript
// Good - descriptive intermediate variables
const isValidUser = user.age >= 18 && user.verified;
const hasPermission = user.role === 'admin' || user.role === 'moderator';
const canAccess = isValidUser && hasPermission;

if (canAccess) {
  // ...
}

// Avoid - complex one-liner
if ((user.age >= 18 && user.verified) &&
    (user.role === 'admin' || user.role === 'moderator')) {
  // ...
}
```

**Avoid deep nesting - use early returns:**
```typescript
// Good - flat structure
function process(data: Data) {
  if (!data.valid) return;
  if (!data.ready) return;
  if (!data.enabled) return;

  doProcessing(data);
}

// Avoid - nested conditions
function process(data: Data) {
  if (data.valid) {
    if (data.ready) {
      if (data.enabled) {
        doProcessing(data);
      }
    }
  }
}
```

## Quality & Style

### Naming Conventions

**Avoid ambiguous names:**
```typescript
// Avoid - valueOf collides with built-in, not descriptive
function valueOf(item: Item): number {
  return item.price;
}

// Good - clear, specific name
function getItemPrice(item: Item): number {
  return item.price;
}
```

**Indicate semantics in names:**
```typescript
// Good - names show meaning
type AttackAgent = { /*...*/ };  // Agent performing attack
type Attacker = { /*...*/ };     // Attacker entity

type Validated = { /*...*/ };    // Passed validation
type Untriaged = { /*...*/ };    // Not yet processed
```

**Case conversion edge cases:**
```typescript
// Be careful with acronyms
function camelToKebab(str: string): string {
  // Wrong: "acceptHTML" → "accept-h-t-m-l"
  return str.replace(/[A-Z]/g, match => `-${match.toLowerCase()}`);

  // Good: "acceptHTML" → "accept-html"
  return str.replace(/(?<![A-Z])[A-Z]/g, match => `-${match.toLowerCase()}`);
}
```

### Documentation & Comments

**Doc comments for non-obvious functions:**
```typescript
/**
 * Calculates coverage score using weighted metrics.
 *
 * @param coverage - Coverage data from endpoint analysis
 * @param weights - Weight for each coverage type (0-1)
 * @returns Normalized score between 0 and 1
 */
function coverageScore(
  coverage: Coverage,
  weights: WeightMap
): number {
  // Implementation
}
```

**Explain WHY, not WHAT:**
```typescript
// Good - explains reasoning
// We use exponential backoff because the API rate limit
// resets gradually, not all at once
const waitTime = Math.pow(2, attempt) * 1000;

// Avoid - obvious from code
// Calculate wait time using exponential backoff
const waitTime = Math.pow(2, attempt) * 1000;
```

**Add provenance for copied code:**
```typescript
// Good - clear origin
// Copied from https://github.com/example/utils/blob/main/hash.ts
function hash(input: string): string {
  // ...
}
```

**Keep comments in sync or remove:**
```typescript
// Avoid - comment is outdated
// Returns null if user not found
function getUser(id: string): User | undefined {
  return users.get(id);
}

// Good - updated or removed
function getUser(id: string): User | undefined {
  return users.get(id);
}
```

### Testing Patterns

**Remove hints from test cases:**
```typescript
// Avoid - makes tests too easy for AI models
const testCase = {
  input: "SELECT * FROM users",
  // This is SQL injection!
  expected: "vulnerability"
};

// Good - let the test prove understanding
const testCase = {
  input: "SELECT * FROM users",
  expected: "vulnerability"
};
```

**Keep test data realistic:**
```typescript
// Good - realistic scenario
test('handles authentication failure', async () => {
  const response = await login('user@example.com', 'wrongpassword');
  expect(response.status).toBe(401);
});

// Avoid - unrealistic test data
test('handles authentication failure', async () => {
  const response = await login('test', 'test');
  expect(response.status).toBe(401);
});
```

**Validate with meaningful errors:**
```typescript
// Good - Zod provides clear parse errors
test('validates user input', () => {
  const result = UserSchema.safeParse(invalidInput);
  expect(result.success).toBe(false);
  if (!result.success) {
    expect(result.error.message).toContain('Invalid email');
  }
});
```

### Code Clarity Red Flags

Watch for these phrases in code reviews - they indicate code needs clarification:

- **"That's a bit curious, could you explain?"** → Code is non-obvious
- **"I don't understand why..."** → Needs documentation or simplification
- **"Could you explain why this is safe?"** → Dangerous pattern or missing validation
- **"This looks suspicious"** → Potential bug or code smell

When you see these, either:
1. Add clear documentation explaining the reasoning
2. Refactor to make the code self-explanatory
3. Add assertions/validation to prove safety

### Eliminate Unnecessary Complexity
- Eliminate unnecessary intermediate variables and explicit undefined checks
- Let defaults and type coercion handle edge cases
- Trust TypeScript's type system to catch errors

## Project Conventions

### ES Modules

**Import extensions are required:**
```typescript
// Good - .js extension (even in .ts files!)
import { foo } from './utils.js';

// Wrong - TypeScript/ES module quirk
import { foo } from './utils';
import { foo } from './utils.ts';
```

This is a TypeScript/ES module requirement - the compiler needs the runtime extension, not the source extension.

### Import Organization

**Use type-only imports to avoid cycles:**
```typescript
// Good - type-only import doesn't create runtime dependency
import type { User } from './types.js';

export function processUser(user: User) {
  // ...
}
```

**Use VSCode "Organise Imports":**
```
Cmd+Shift+P → "Organise Imports"
```

This automatically:
- Groups and sorts imports
- Removes unused imports
- Fixes formatting

**Avoid dynamic imports unless necessary:**
```typescript
// Avoid - only use for cyclic dependency workarounds
const { helper } = await import('./utils.js');

// Good - static import
import { helper } from './utils.js';

// When you must use dynamic imports, consider if you can
// break the cycle by restructuring your modules instead
```

### Entrypoint Files
- Entry point files (like `src/*.ts` in some projects) should NOT export anything
- Keep entry points as pure executables
- Place reusable code in library files

### ESLint and Prettier
- Follow project-specific ESLint rules (check `packages/eslint-config/` or `.eslintrc`)
- Ensure Prettier is configured and enforced
- Run linting and formatting checks before committing

### Avoid Over-Engineering
- Only make changes that are directly requested or clearly necessary
- Keep solutions simple and focused
- Don't add features, refactor code, or make "improvements" beyond what was asked
- A bug fix doesn't need surrounding code cleaned up
- A simple feature doesn't need extra configurability
- Only add comments where the logic isn't self-evident

### Minimal Abstractions
- Don't add error handling, fallbacks, or validation for scenarios that can't happen
- Trust internal code and framework guarantees
- Only validate at system boundaries (user input, external APIs)
- Don't use feature flags or backwards-compatibility shims when you can just change the code
- Don't create helpers, utilities, or abstractions for one-time operations
- Don't design for hypothetical future requirements
- Three similar lines of code is better than a premature abstraction

### No Backwards-Compatibility Hacks
- Avoid backwards-compatibility hacks like:
  - Renaming unused variables to `_vars`
  - Re-exporting types that are no longer used
  - Adding `// removed` comments for removed code
- If something is unused, delete it completely

### Unit Testing
- Mirror source structure in test files
- Use modern testing frameworks (Vitest, Jest, etc.)
- Write focused, fast unit tests
- Keep tests close to the code they test
- Use descriptive test names
- Group related tests with `describe` blocks

### Variable Declaration
- Use `const` by default - prevents accidental reassignment
- Don't use unnecessary `= undefined` when declaring - let inference handle it
- Use `as const` for literal types that shouldn't be widened

```typescript
// Good
const config = { host: 'localhost', port: 3000 } as const;
// Type: { readonly host: "localhost"; readonly port: 3000 }

// Avoid
const config = { host: 'localhost', port: 3000 };
// Type: { host: string; port: number } - types are widened
```

## Summary Principles

The overarching philosophy from XBOW's coding standards:

1. **Type Safety First** - Use TypeScript's type system to prevent errors at compile time
2. **Schema-Driven Design** - Zod schemas are the source of truth for runtime validation
3. **Functional Clarity** - Leverage functional patterns and existing utilities effectively
4. **Simplicity Over Cleverness** - Prefer straightforward code over complex patterns
5. **Clear Abstractions** - Functions should have single, clear purposes with explicit dependencies
6. **Documentation Where It Matters** - Explain WHY, especially for non-obvious code
7. **Consistency** - Reuse patterns and utilities from the codebase
8. **Performance Awareness** - Consider scalability, but not at the expense of clarity

**Make invalid states unrepresentable through better typing and design, then keep the code simple, clear, and well-documented.**

## Project-Specific Considerations

Some XBOW projects may have additional requirements:
- Prompt inspection requirements for AI-powered applications
- Custom validation frameworks
- Specific import patterns or conventions

Always check the project's README or CLAUDE.md for project-specific guidelines.

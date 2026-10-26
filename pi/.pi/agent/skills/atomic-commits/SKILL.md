---
name: atomic-commits
description: Plan, create, and rewrite Git commit series as independent, dependency-ordered changes. Use when planning a multi-commit change, creating commits, incorporating review fixes, splitting or squashing commits, or cleaning a branch before a PR. Verify every commit independently, not just the tip.
---

# Atomic Commits

A branch's commits are the cleanest sequence of steps from main to the final result, not a log of how the work happened.

## Rules

- Each commit is one change that stands alone: it builds, typechecks and passes the tests without any later commit. Prefer one-line messages; if a commit needs two lines to describe, split it.
- No commit undoes another. Never introduce something in one commit and remove, reshape or flag-gate it in a later one: rewrite the earlier commit instead. This covers helpers added then inlined, files added then deleted, and behaviour switched on then put behind a flag.
- A fix belongs in the commit that introduced the problem. Apply it with `git commit --fixup <sha>` and `git rebase -i --autosquash`, never as a new commit at the tip. Fixup commits are temporary and must be autosquashed before the series is presented as done. Formatting, import sorting and review fixes are never commits of their own.
- Order commits by dependency: shared types before their users, and the wiring that changes production behaviour last, behind a flag where it defaults on. Introduce that wiring and its flag together, not as separate enable-then-gate commits.
- Rebase onto main; never merge main into the branch.
- Verify every commit independently, not only the tip, by running the typecheck and tests at each commit. Do this before declaring a series done.

## Scope and safety

- Loading this skill does not itself authorize committing, rewriting history, or pushing. Follow the user's requested scope; for a review-only request, report a proposed series without changing history.
- Inspect the working tree, index, current branch, upstream, and branch history first. Identify the repository's actual main reference; ask if it is ambiguous or absent.
- Preserve unrelated staged and unstaged work. Stage explicit paths or hunks; never sweep unrelated changes into a commit or discard them to make a rebase convenient.
- Before rewriting committed history, record the original HEAD and create a local backup ref. Confirm before rewriting published/shared commits unless the user has explicitly authorized that rewrite.
- Never force-push without explicit authorization. If authorized, use `--force-with-lease`, not `--force`.

## Workflow

### 1. Design the final series

Inspect the complete diff against main and read the repository's contribution and validation instructions. Describe the intended commits with one-line messages and their dependencies before staging.

Group code, its tests, necessary documentation, formatting, and import changes into the same logical commit. Shared types or helpers may precede their users only if that earlier commit is meaningful and passes validation independently. Do not create scaffolding that a later commit replaces or deletes.

Plan the final form directly. If the proposed sequence contains an add-then-remove, enable-then-gate, or introduce-then-fix step, fold it into the originating change before committing.

### 2. Build or rewrite the series

Stage one logical change at a time and inspect the staged diff. When correcting an existing branch commit, target its SHA with `git commit --fixup <sha>`, then autosquash using `git rebase -i --autosquash <main-ref>`.

A fixup commit at the tip is only a temporary editing step, never the final history. Split corrections across their originating commits when needed. If an earlier helper, file, or design changes, rewrite its original commit and adjust dependent commits rather than recording the abandoned version.

Rebase onto main instead of merging it. Stop on conflicts, inspect their meaning, and preserve the intended result; do not blindly choose one side or skip commits. Recheck the final diff after rewriting.

### 3. Verify every final commit

After the last rewrite or rebase, enumerate every commit in `<main-ref>..HEAD` in dependency order. Validate the exact tree of each commit, preferably in a disposable detached worktree so later changes and the user's working tree cannot make an earlier commit pass accidentally.

For every commit:

1. Set up dependencies using that commit's manifests and lockfiles, following the repository's documented, lockfile-preserving installation command.
2. Run the repository-native build, typecheck, and test commands applicable to the change. Prefer documented scripts such as `pnpm test` over direct runner invocations.
3. Record the SHA, one-line message, commands run, and results.

Do not test only the tip or run earlier checks against dependencies or generated output left over from later commits. If a check fails, fix the originating commit, autosquash, and repeat validation for the final series. Previous results do not establish that rewritten SHAs pass.

If required checks cannot run because of missing services, credentials, tooling, or an existing baseline failure, report exactly what remains unverified. Do not call the series done or all-green. If a repository has no build or typecheck command, say so rather than inventing one or implying it passed.

### 4. Hand back the series

Report the ordered commit list and per-commit validation results. Check that the final series contains no leftover fixup/squash commits, standalone cleanup or review-fix commits, merge-from-main commits, or changes later undone within the branch.

State any validation gaps and whether history was rewritten or pushed. Keep the backup ref available for recovery and leave unrelated work intact.

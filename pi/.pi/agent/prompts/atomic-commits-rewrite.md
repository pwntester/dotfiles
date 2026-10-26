---
description: Rewrite this branch as a backed-up, independently verified atomic commit series
argument-hint: "[additional scope or constraints]"
---
Read `~/.pi/agent/skills/atomic-commits/SKILL.md` and follow it to rewrite the
current branch's commits on top of main. This is a request to perform the local
history rewrite, not merely propose a plan. It does not authorize pushing.

Preserve the intended final changes: reconstruct their history, not the
implementation. Preserve all existing staged, unstaged, and untracked work and
its staged/unstaged state; do not include it in the new commits unless explicitly
requested. If satisfying the skill requires changing the final implementation,
explain why and ask before making that change.

1. Inspect the repository, working tree, index, upstream, and branch history.
   Identify the actual main reference and the branch-specific commit range.
   Stop if on main, detached HEAD, or an ambiguous base. If there are no
   branch-specific commits, report that there is nothing to rewrite.
2. Record the starting HEAD and create a named local backup ref before rewriting.
   A backup ref protects committed history, not uncommitted work: preserve that
   separately, preferably by doing reconstruction in an isolated worktree. Do not
   discard changes with a hard reset or clean. If the commits are published or
   shared, confirm before rewriting unless the user explicitly authorized that.
3. Outline the dependency-ordered commit series, then perform the rewrite.
   Rebase onto main; never merge main into the branch. Follow the skill's rules
   for one-change commits, fixups, flags, and eliminating abandoned intermediate
   designs. Autosquash all temporary fixups into their originating commits.
4. Verify every final commit independently using the repository-native build,
   typecheck, and test commands. After any further rewrite, verify the final
   series again. Report unavailable or failing checks; do not claim completion
   while required validation remains unresolved.
5. Compare the rewritten result with the backed-up branch, accounting for updates
   from main and approved conflict resolutions. Confirm the intended changes and
   original uncommitted work are preserved. Report the backup ref, ordered commit
   list, and per-commit validation results. Keep the backup ref and do not push.

## Additional scope or constraints

$ARGUMENTS

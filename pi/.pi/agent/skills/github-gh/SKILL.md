---
name: github-gh
description: Interact with GitHub (issues, pull requests, repos, releases, workflows, gists, code/org search, reviews, comments) via the `gh` CLI. Use when the user asks to read, create, update, comment on, review, merge, or search anything on GitHub — including "show me issue/PR #X", "open a PR", "list my repos", "what's failing in CI", "comment on issue", "merge PR", "create issue", or to replace a GitHub MCP server.
---

# github-gh

Use the pre-authenticated `gh` CLI as a replacement for a GitHub MCP server. It's installed at `/opt/homebrew/bin/gh`, authenticated (`gh auth status` to confirm), and has scopes: `gist, read:org, read:packages, repo, workflow`.

## Core principles

1. **Always prefer `--json` + `--jq`** for machine-readable output — don't parse human formatted text. Use `gh <cmd> --help` if unsure which fields exist.
2. **Non-interactive only.** Always pass `--yes`, `--body`, `--title`, `-R owner/repo`, etc. Never rely on a TTY prompt.
3. **Scope to a repo explicitly** with `-R owner/repo` unless you're certain cwd is inside the target repo. When in doubt: `gh repo view --json nameWithOwner -q .nameWithOwner`.
4. **Two accounts configured** (`pwntester` active, `david-421` inactive). Switch with `gh auth switch -u <user>` if the task requires it.
5. **Be thoughtful with destructive actions** (`pr merge`, `issue close`, `repo delete`, `release delete`, force pushes). Confirm with the user first unless they've already asked explicitly.
6. **For bodies use `--body-file -` with a heredoc** (or a temp file) when the content is multi-line or contains special chars; single-line `--body "..."` is fine otherwise.

## Quick reference — common tasks

### Repos
```bash
gh repo view owner/repo --json name,description,defaultBranchRef,url,isPrivate,pushedAt
gh repo list <user-or-org> --limit 100 --json name,description,isPrivate,pushedAt,url
gh repo clone owner/repo -- --depth 1
gh repo create owner/repo --private --source=. --push            # from existing dir
gh repo fork owner/repo --clone=false
gh repo set-default owner/repo                                   # sets upstream for gh in cwd
```

### Issues
```bash
# List / search
gh issue list -R owner/repo --state open --limit 50 \
  --json number,title,author,labels,updatedAt,url
gh search issues "is:issue is:open author:@me" --limit 50 \
  --json repository,number,title,url

# Read
gh issue view 123 -R owner/repo --json number,title,body,state,author,labels,comments,url
gh issue view 123 -R owner/repo --comments           # human-readable w/ comments

# Create / comment / edit / close
gh issue create -R owner/repo --title "..." --body-file - <<'EOF'
Body in markdown.
EOF
gh issue comment 123 -R owner/repo --body "LGTM"
gh issue edit 123 -R owner/repo --add-label bug --add-assignee @me --milestone "v1.2"
gh issue close 123 -R owner/repo --reason "completed"   # or "not planned"
gh issue reopen 123 -R owner/repo
```

### Pull requests
```bash
# Discover
gh pr list -R owner/repo --state open --limit 50 \
  --json number,title,author,isDraft,headRefName,baseRefName,updatedAt,url
gh pr status                                              # PRs for current branch/user
gh search prs "is:pr is:open review-requested:@me" --json repository,number,title,url

# Read
gh pr view 456 -R owner/repo --json number,title,body,state,isDraft,mergeable,\
mergeStateStatus,reviewDecision,headRefName,baseRefName,author,labels,files,url
gh pr diff 456 -R owner/repo                              # full diff
gh pr diff 456 -R owner/repo --name-only                  # just changed files
gh pr checks 456 -R owner/repo                            # CI status

# Create
gh pr create -R owner/repo --base main --head feature/x \
  --title "Add X" --body-file - <<'EOF'
## Summary
...
## Test plan
...
EOF
gh pr create --fill                                       # use commit msg as title/body
gh pr create --draft                                      # draft PR

# Review / comment / merge
gh pr comment 456 -R owner/repo --body "Nit: ..."
gh pr review 456 -R owner/repo --approve --body "LGTM"    # or --request-changes / --comment
gh pr ready 456 -R owner/repo                             # un-draft
gh pr merge 456 -R owner/repo --squash --delete-branch --auto   # queue for auto-merge
gh pr close 456 -R owner/repo
gh pr checkout 456 -R owner/repo                          # check out locally
```

### Reviews — line-level comments
`gh` has no first-class "comment on line X" flag. Use the REST API:
```bash
gh api -X POST repos/owner/repo/pulls/456/comments \
  -f body="Suggest using ::Foo here." \
  -f commit_id="$(gh pr view 456 -R owner/repo --json headRefOid -q .headRefOid)" \
  -f path="src/foo.rb" \
  -F line=42 -f side=RIGHT
```

### Workflows / Actions / CI
```bash
gh workflow list -R owner/repo
gh workflow view <name-or-id> -R owner/repo --yaml
gh workflow run ci.yml -R owner/repo -f key=value -r main
gh run list -R owner/repo --limit 20 \
  --json databaseId,name,status,conclusion,headBranch,event,createdAt,url
gh run view <run-id> -R owner/repo --log-failed           # only failed step logs
gh run watch <run-id> -R owner/repo                       # block until done
gh run rerun <run-id> -R owner/repo --failed
gh run cancel <run-id> -R owner/repo
```

### Releases
```bash
gh release list -R owner/repo --limit 20
gh release view v1.2.3 -R owner/repo --json tagName,name,body,assets,publishedAt
gh release create v1.2.3 -R owner/repo --title "v1.2.3" --notes-file CHANGES.md \
  ./dist/*.tar.gz ./dist/*.sha256
gh release download v1.2.3 -R owner/repo -D /tmp/rel
gh release delete v1.2.3 -R owner/repo --yes --cleanup-tag
```

### Gists
```bash
gh gist create file.md --public --desc "Notes"
gh gist list --limit 30
gh gist view <id> --files
gh gist edit <id> -f file.md
```

### Search (scales across all of GitHub)
```bash
gh search code "symbol:parse_request language:python" --limit 30 \
  --json repository,path,url
gh search repos "topic:llm stars:>500" --limit 30 --json nameWithOwner,stargazersCount,url
gh search commits "fix memory leak" -R owner/repo --limit 20
gh search issues "is:issue label:bug is:open commenter:@me"
gh search prs "is:pr author:@me is:merged" --limit 30
```

### Users / orgs
```bash
gh api user -q .login
gh api user/repos --paginate --jq '.[] | {name: .full_name, private}'
gh api orgs/<org>/members --paginate --jq '.[].login'
```

### Raw REST / GraphQL escape hatch
When a feature isn't in `gh <subcommand>`, drop to the API:
```bash
gh api repos/owner/repo/issues/123/timeline --paginate
gh api -X PATCH repos/owner/repo/issues/123 -f state=closed -f state_reason=not_planned
gh api graphql -f query='
  query($o:String!,$r:String!){
    repository(owner:$o,name:$r){ issues(states:OPEN,first:5){ nodes{ number title } } }
  }' -F o=owner -F r=repo
```

## Recipes

### "Summarize open PRs I need to review"
```bash
gh search prs "is:pr is:open review-requested:@me archived:false" \
  --json repository,number,title,author,updatedAt,url \
  --jq '.[] | "\(.repository.nameWithOwner)#\(.number) — \(.title) (by \(.author.login))"'
```

### "What's failing in the latest CI run on this branch?"
```bash
branch=$(git branch --show-current)
run=$(gh run list --branch "$branch" --limit 1 --json databaseId -q '.[0].databaseId')
gh run view "$run" --log-failed
```

### "Open a PR from the current branch with a generated body"
```bash
gh pr create --fill --base main --web=false
```

### "Post a review comment on a specific line"
See the REST snippet under *Reviews* above.

### "Bulk-close stale issues"
```bash
gh issue list -R owner/repo --search "updated:<2025-01-01 is:open" \
  --json number -q '.[].number' \
| xargs -n1 -I{} gh issue close {} -R owner/repo --reason "not planned"
```

## Gotchas

- `--jq` uses `gojq` syntax — same as `jq` for 99% of queries.
- `gh api` responses paginate at 30 by default. Use `--paginate` for full results.
- Auth: if a call 404s on a private repo, you may be on the wrong account — check `gh auth status` and switch with `gh auth switch`.
- `gh pr merge --auto` requires branch protection's auto-merge to be enabled on the repo.
- `gh pr create` fails from a detached HEAD or if the branch isn't pushed; push first (`git push -u origin HEAD`).
- For very long bodies, write to a tmp file and pass `--body-file /tmp/body.md` — heredocs to `--body-file -` also work.
- The active account is `pwntester`; `david-421` is configured but inactive.

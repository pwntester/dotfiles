---
name: anarlog-cli
description: Read, search, export, and sync local Anarlog meeting notes and transcripts through the Anarlog MCP server or CLI. Use when the user asks to find, read, summarize, or sync meetings, transcripts, decisions, participants, or action items.
---

# Anarlog local meeting access

Use Anarlog as the canonical source for new meeting notes and transcripts.

Prefer the Anarlog MCP server when it is available because it exposes typed, read-only meeting tools. Use the local CLI as the reliable fallback.

- Binary: `/Users/pwntester/.local/bin/anarlog`
- Database: managed by Anarlog; do not query or modify SQLite directly
- Authentication: none required for local meetings
- Help: `anarlog --help` or `anarlog meetings <command> --help`

## MCP configuration

```json
{
  "mcpServers": {
    "anarlog": {
      "command": "/Users/pwntester/.local/bin/anarlog",
      "args": ["mcp"]
    }
  }
}
```

Read-only MCP tools:

| Tool | Purpose |
|---|---|
| `list_meetings` | List or resolve meetings by title/ID, with pagination |
| `get_meeting` | Read metadata, memo, summaries, participants, and action items |
| `get_meeting_transcript` | Read up to 500 transcript words per page |
| `get_recurring_meeting_history` | Read meetings from the same recurring series |

Proposal tools stage edits for human review in the desktop app. Do not call them unless the user explicitly asks to change an Anarlog meeting.

## Required CLI preflight

Before CLI-based work, run:

```bash
/Users/pwntester/.local/bin/anarlog --json doctor
```

Continue only when `.data.ready` is `true` and `.data.database.schema_ready` is `true`. If not ready, report the database error and stop; do not bypass the CLI by opening SQLite directly.

## CLI commands

| Command | Purpose |
|---|---|
| `anarlog --json doctor` | Verify local read-only access |
| `anarlog --json meetings list` | List meetings |
| `anarlog --json meetings get <id>` | Read metadata, notes, summaries, participants, and action items |
| `anarlog --json meetings note <id> --kind all` | Read note and summary documents |
| `anarlog --json meetings transcript <id>` | Read a bounded transcript page |
| `anarlog meetings history <id>` | Read recurring-series history |
| `anarlog meetings export <id> --format markdown` | Export a complete meeting, including its transcript |

JSON responses use a `.data` envelope and, for list/transcript commands, a `.pagination` object. Check `.pagination.next_offset` and continue until it is `null` when completeness matters.

An ad-hoc recording may have an empty `started_at`. Use `started_at` when non-empty and otherwise use `created_at` as the meeting timestamp.

## Common recipes

### List recent meetings

```bash
anarlog --json meetings list --limit 200 --offset 0 | jq .
```

Continue with `--offset <next_offset>` when pagination returns another page. The CLI has no date-range flag; filter timestamps locally.

### Resolve a meeting by title

```bash
anarlog --json meetings list --query 'standup' --limit 50 | jq \
  '.data[] | {id, title, started_at, created_at}'
```

`--query` searches meeting titles and IDs, not transcript bodies.

### Read a meeting

```bash
anarlog --json meetings get <id> | jq .data
```

Summaries and transcripts are separate records. Never present a summary as verbatim transcript text.

### Read a complete transcript

```bash
anarlog --json meetings transcript <id> --limit 500 --offset 0
```

If `.pagination.next_offset` is non-null, repeat with that offset. Preserve page order. A transcript is complete only after the final page.

### Export a complete meeting

```bash
anarlog meetings export <id> \
  --format markdown \
  --output meeting.md
```

The Markdown export includes metadata, notes, summaries, action items, and the full available transcript. It refuses to overwrite an existing file unless `--force` is supplied.

## Search and evidence rules

- Resolve candidate meetings with `list_meetings`, then read each candidate with `get_meeting`.
- Read transcript pages when exact wording or evidence matters.
- Prefer summaries for discovery and transcripts for consequential claims.
- If no transcript exists, say so; do not reconstruct omitted dialogue from a summary.
- Soniqo live transcription can omit code-switched Spanish during an English-led recording. Never infer missing bilingual content.
- Anarlog owns local database writes. Use the CLI/MCP rather than direct SQLite access.

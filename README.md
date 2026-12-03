# Dotfiles

Application configuration is organized by package (for example, `tmux/.config/tmux/`). Keep authored configuration in Git, not application downloads or machine/session state.

## XDG configuration layout

Top-level application directories use `~/.config/<app> -> ~/dotfiles/<app>/.config/<app>`. The Git package retains `git/.gitconfig` as the canonical config used by `~/.gitconfig`; `git/.config/git/.gitconfig` links back to it. The existing global ignore files are preserved without combining their rules.

Newly normalized packages use allowlists in `.gitignore`: only reviewed configuration is eligible for Git. Rex bindings, pnpm/uv settings, OpenCode Mobile tunnel settings, Google Cloud account/project selection, and Git ignore rules are included. Credential links may be tracked, but never their target contents. Review configuration for secrets before expanding an allowlist.

Authentication databases, tokens, Copilot trusted-folder state, logs, caches, downloads, and machine/session state stay ignored. Packages containing only local state have a `.gitkeep`; this preserves the layout, not a Git backup of that state. The session-created `~/.config/.pi/` directory is local harness state, not an application configuration package.

## Secrets

Static API keys belong in `~/.config/secrets/env`, not in tracked configuration. On this machine the links are:

```text
~/.config/secrets
  -> ~/dotfiles/secrets/.config/secrets
  -> ~/.local/share/dotfiles-private/secrets
```

The actual secret files are outside the repository. The entire `secrets/` package (including its bridge symlink) is ignored and must be created locally on a new machine. Git does not back up the private store; use an appropriate private backup separately. Keep consumers pointing at `~/.config/secrets/...`, not the old `~/dotfiles/secrets/...` paths.

```sh
chmod 700 ~/.config/secrets
chmod 600 ~/.config/secrets/env
```

Source this trusted file only in shells or launchers that need its exported variables. MCP configuration supports `${VARIABLE_NAME}` references instead of literal credentials.

Keep OAuth credentials in their application-managed stores so login and token refresh continue to work. These files are intentionally ignored:

- `pi/.pi/agent/auth.json`
- `pi/.pi/agent/mcp-auth.json`
- `pi/.pi/agent/mcp-oauth/`
- `gemini/.gemini/oauth_creds.json`
- `gh/.config/gh/hosts.yml` and backups
- `loupedeck/.loupedeck/homeassistant/homeassistant.json`
- `github-copilot/.config/github-copilot/` except the credential symlink `apps.json`
- `google-calendar-mcp/.config/google-calendar-mcp/tokens.json`
- Cloud SDK credentials, Google Workspace credentials, ngrok authentication, and XBOW key files in their respective packages

`~/.config/github-copilot/apps.json` and Google Calendar's `gcp-oauth.keys.json` point through `~/.config/secrets/`. When consolidating duplicate credential files, preserve the currently used value and back up the displaced copy privately; do not merge OAuth token strings. Other application-managed authentication state remains in place and ignored.

Credential files should be mode `600`, and credential directories mode `700`. Do not force-add ignored files. If a credential was ever pushed, revoke or rotate it: deleting a file in a later commit does not remove it from Git history.

## Local state and plugins

Pi configuration, extensions, prompts, skills, and themes are tracked. Authentication, model caches, transcripts, missions, logs, backups, and installed packages stay local. Copilot downloads/history, Gemini account state, and Herdr session snapshots also stay local.

Tmux and Herdr plugin checkouts are ignored, not submodules. Keep declarations in `tmux/.config/tmux/tmux.conf` and `herdr/.config/herdr/plugins.json`; install plugins through their respective plugin managers. A fresh checkout does not include downloaded plugins or credentials.

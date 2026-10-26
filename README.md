# Dotfiles

Application configuration is organized by package (for example, `tmux/.config/tmux/`). Keep authored configuration in Git, not application downloads or machine/session state.

## Secrets

Static API keys belong in `~/.config/secrets/env`, not in tracked configuration. On this machine, `~/.config/secrets` points to the ignored `secrets/` directory in this repository. The symlink does not move secrets outside the repository; the ignore rules prevent ordinary staging, and filesystem permissions restrict local access.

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

Credential files should be mode `600`, and credential directories mode `700`. Do not force-add ignored files. If a credential was ever pushed, revoke or rotate it: deleting a file in a later commit does not remove it from Git history.

## Local state and plugins

Pi configuration, extensions, prompts, skills, and themes are tracked. Authentication, model caches, transcripts, missions, logs, backups, and installed packages stay local. Copilot downloads/history, Gemini account state, and Herdr session snapshots also stay local.

Tmux and Herdr plugin checkouts are ignored, not submodules. Keep declarations in `tmux/.config/tmux/tmux.conf` and `herdr/.config/herdr/plugins.json`; install plugins through their respective plugin managers. A fresh checkout does not include downloaded plugins or credentials.

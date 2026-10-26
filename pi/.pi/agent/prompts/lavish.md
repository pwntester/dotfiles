---
description: Create or review an interactive HTML artifact with Lavish
argument-hint: "[what the artifact should show]"
---
Use Lavish Editor for the request below. First read the installed Lavish skill at
`~/mutable_node_modules/lib/node_modules/lavish-axi/skills/lavish/SKILL.md`, then
consult the installed CLI's help, design guidance, and relevant playbooks.

Local setup overrides:
- Use the globally installed `lavish-axi` directly instead of `npx -y lavish-axi`.
  Its version is managed in `~/.config/nix/flake.nix`; do not install or self-update it.
- Prefix Lavish commands with `LAVISH_AXI_HOST=127.0.0.1` to keep the review server
  on loopback unless the user explicitly requests access from another device.
- Keep artifacts local. Do not publish or upload them to a sharing service unless
  the user explicitly requests it.

## Request

$ARGUMENTS

If no request was provided, infer what to visualize from the current conversation.

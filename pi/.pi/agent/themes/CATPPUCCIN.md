# Local Catppuccin themes

These are locally maintained copies of the four static theme files from the previously installed `@sherif-fanous/pi-catppuccin` version `0.2.0`. They are not an npm-managed package and are not updated by `pi update --extensions`.

## Files

- `catppuccin-latte.json` — light
- `catppuccin-frappe.json` — dark
- `catppuccin-macchiato.json` — dark
- `catppuccin-mocha.json` — dark

Pi discovers these files in `~/.pi/agent/themes/`. Select them through `/settings` → Theme. Edit the JSON files directly; Pi hot-reloads the active personal theme.

## Provenance and maintenance

- Source: https://github.com/sherif-fanous/pi-catppuccin
- Baseline: the locally installed npm package, version `0.2.0`; no new upstream download was used.
- The theme JSON files were copied unchanged. The installed package contained no executable extensions, dependencies, or lifecycle scripts.
- MIT license: see `catppuccin.LICENSE` (copyright Sherif Fanous).
- Apply future upstream changes only after manually reviewing the diff. Reinstalling the npm package would restore the upstream package dependency and duplicate these theme names.

Vendoring prevents future npm updates from changing these copies; it is not proof of the original package's authenticity or a security guarantee for Pi or other installed extensions.

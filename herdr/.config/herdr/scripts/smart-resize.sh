#!/usr/bin/env bash
# Keep Option/Alt+H/J/K/L Vim-aware, like the former tmux resize bindings.
set -euo pipefail

direction="${1:?usage: smart-resize.sh <left|down|up|right>}"
case "$direction" in
  left)  key="alt+h" ;;
  down)  key="alt+j" ;;
  up)    key="alt+k" ;;
  right) key="alt+l" ;;
  *) echo "smart-resize.sh: unknown direction: $direction" >&2; exit 2 ;;
esac

herdr="${HERDR_BIN_PATH:-herdr}"
# Detached keybindings supply ACTIVE_PANE_ID; manual calls use PANE_ID.
# Pin every operation to that pane, even if the user changes focus.
pane="${HERDR_ACTIVE_PANE_ID:-${HERDR_PANE_ID:-}}"
: "${pane:?smart-resize.sh requires a Herdr pane}"

process_info="$("$herdr" pane process-info --pane "$pane")"
# Use the same Vim matcher as Smart Splits' Herdr navigation helper.
is_vim="$(jq -r '
  any(.result.process_info.foreground_processes[]?;
      .name | ascii_downcase | test("^g?(view|l?n?vim?x?)(diff)?$"))
' <<< "$process_info")"

if [ "$is_vim" = true ]; then
  exec "$herdr" pane send-keys "$pane" "$key"
fi

# Herdr uses fractional split ratios, not tmux cell counts. Use its default step.
exec "$herdr" pane resize --pane "$pane" --direction "$direction"

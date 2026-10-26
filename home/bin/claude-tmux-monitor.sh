#!/bin/bash
# Host monitor script for Claude Code notifications
# Monitors notification files and updates tmux window status

NOTIFICATION_DIR=~/.claude/notifications
mkdir -p "$NOTIFICATION_DIR"

# Log file for debugging
LOG_FILE=~/.claude/monitor.log

log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$LOG_FILE"
}

# Function to update tmux window status
update_tmux_status() {
  local event="$1"
  local pane="$2"

  # Skip if pane is unknown or not set
  if [[ "$pane" == "unknown" || -z "$pane" ]]; then
    log "Skipping update for unknown pane"
    return
  fi

  # Get window ID from pane to target the correct window
  local window=$(tmux display-message -p -t "$pane" '#{window_id}' 2>/dev/null)
  if [[ -z "$window" ]]; then
    log "Failed to get window for pane $pane"
    return
  fi

  case "$event" in
    prompt_submitted)
      tmux set-option -w -t "$window" @claude_status "⚙️" 2>/dev/null
      log "Updated window $window: ⚙️ (working)"
      ;;
    notification)
      tmux set-option -w -t "$window" @claude_status "💬" 2>/dev/null
      log "Updated window $window: 💬 (waiting)"
      ;;
    stopped)
      tmux set-option -w -t "$window" @claude_status "✅" 2>/dev/null
      log "Updated window $window: ✅ (done)"
      ;;
    *)
      log "Unknown event: $event"
      ;;
  esac
}

# Cleanup old session files (older than 1 hour)
cleanup_old_sessions() {
  local count=$(find "$NOTIFICATION_DIR" -type f ! -name ".tmp.*" ! -name "*.log" -mmin +60 | wc -l)
  if [[ $count -gt 0 ]]; then
    find "$NOTIFICATION_DIR" -type f ! -name ".tmp.*" ! -name "*.log" -mmin +60 -delete
    log "Cleaned up $count old session file(s)"
  fi
}

log "Starting Claude Code tmux monitor"

# Initial cleanup
cleanup_old_sessions

# Check if fswatch is available (macOS)
if command -v fswatch &> /dev/null; then
  log "Using fswatch for file monitoring (instant notifications)"

  # Run cleanup in background
  (
    while true; do
      sleep 600  # Every 10 minutes
      cleanup_old_sessions
    done
  ) &
  CLEANUP_PID=$!

  # Monitor notification directory for changes using fswatch
  fswatch -0 --event Created --event Updated "$NOTIFICATION_DIR" 2>/dev/null | while IFS= read -r -d '' filepath; do
    filename=$(basename "$filepath")

    # Skip temporary files, log files, and tracking directory
    if [[ "$filename" == .tmp.* || "$filename" == *.log || "$filename" == .tracking ]]; then
      continue
    fi

    notification_file="$filepath"

    if [[ -f "$notification_file" ]]; then
      # Parse JSON notification
      event=$(jq -r '.event' "$notification_file" 2>/dev/null)
      pane=$(jq -r '.pane' "$notification_file" 2>/dev/null)

      if [[ -n "$event" && -n "$pane" ]]; then
        update_tmux_status "$event" "$pane"
      fi
    fi
  done

  # Cleanup on exit
  kill $CLEANUP_PID 2>/dev/null

# Check if inotifywait is available (Linux)
elif command -v inotifywait &> /dev/null; then
  log "Using inotifywait for file monitoring (instant notifications)"

  # Run cleanup in background
  (
    while true; do
      sleep 600  # Every 10 minutes
      cleanup_old_sessions
    done
  ) &
  CLEANUP_PID=$!

  # Monitor notification directory for changes
  inotifywait -m -e modify,create "$NOTIFICATION_DIR" --format '%f' 2>/dev/null | while read -r filename; do
    # Skip temporary files and log files
    if [[ "$filename" == .tmp.* || "$filename" == *.log ]]; then
      continue
    fi

    notification_file="$NOTIFICATION_DIR/$filename"

    if [[ -f "$notification_file" ]]; then
      # Parse JSON notification
      event=$(jq -r '.event' "$notification_file" 2>/dev/null)
      pane=$(jq -r '.pane' "$notification_file" 2>/dev/null)

      if [[ -n "$event" && -n "$pane" ]]; then
        update_tmux_status "$event" "$pane"
      fi
    fi
  done

  # Cleanup on exit
  kill $CLEANUP_PID 2>/dev/null

else
  # Fallback for macOS or systems without inotifywait - use polling
  log "Using polling for file monitoring (inotifywait not available)"

  # Create tracking directory for modification times
  TRACK_DIR="$NOTIFICATION_DIR/.tracking"
  mkdir -p "$TRACK_DIR"

  cleanup_counter=0

  while true; do
    # Check all notification files
    for notification_file in "$NOTIFICATION_DIR"/*; do
      # Skip if no files exist
      [[ -e "$notification_file" ]] || continue

      # Skip temporary files, log files, and tracking directory
      filename=$(basename "$notification_file")
      if [[ "$filename" == .tmp.* || "$filename" == *.log || "$filename" == .tracking ]]; then
        continue
      fi

      # Get modification time
      mod_time=$(stat -f %m "$notification_file" 2>/dev/null || stat -c %Y "$notification_file" 2>/dev/null)

      # Check tracking file
      track_file="$TRACK_DIR/$filename"
      if [[ -f "$track_file" ]]; then
        last_mod=$(cat "$track_file")
      else
        last_mod=""
      fi

      # Check if this is a new or modified file
      if [[ "$last_mod" != "$mod_time" ]]; then
        echo "$mod_time" > "$track_file"

        # Parse JSON notification
        event=$(jq -r '.event' "$notification_file" 2>/dev/null)
        pane=$(jq -r '.pane' "$notification_file" 2>/dev/null)

        if [[ -n "$event" && -n "$pane" ]]; then
          update_tmux_status "$event" "$pane"
        fi
      fi
    done

    # Periodic cleanup (every ~60 iterations = ~30 seconds)
    cleanup_counter=$((cleanup_counter + 1))
    if [[ $((cleanup_counter % 60)) -eq 0 ]]; then
      cleanup_old_sessions
      # Also clean tracking files for deleted notifications
      for track_file in "$TRACK_DIR"/*; do
        [[ -e "$track_file" ]] || continue
        filename=$(basename "$track_file")
        if [[ ! -f "$NOTIFICATION_DIR/$filename" ]]; then
          rm -f "$track_file"
        fi
      done
    fi

    sleep 0.5
  done
fi

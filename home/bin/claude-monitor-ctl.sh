#!/bin/bash
# Control script for Claude Code tmux monitor

MONITOR_SCRIPT=~/bin/claude-tmux-monitor.sh
PID_FILE=~/.claude/monitor.pid
LOG_FILE=~/.claude/monitor.log
NOTIFICATION_DIR=~/.claude/notifications

start() {
  if [[ -f "$PID_FILE" ]]; then
    pid=$(cat "$PID_FILE")
    if ps -p "$pid" > /dev/null 2>&1; then
      echo "Monitor is already running (PID: $pid)"
      return 1
    else
      echo "Removing stale PID file"
      rm -f "$PID_FILE"
    fi
  fi

  echo "Starting Claude Code tmux monitor..."
  nohup "$MONITOR_SCRIPT" >> "$LOG_FILE" 2>&1 &
  echo $! > "$PID_FILE"
  echo "Monitor started (PID: $(cat "$PID_FILE"))"
  echo "Log file: $LOG_FILE"
}

stop() {
  # Kill all instances of the monitor script and fswatch
  local monitor_count=$(pgrep -f "claude-tmux-monitor.sh" | wc -l)
  local fswatch_count=$(pgrep -f "fswatch.*notifications" | wc -l)

  if [[ $monitor_count -gt 0 || $fswatch_count -gt 0 ]]; then
    echo "Stopping all monitor instances..."
    echo "  - Monitor scripts: $monitor_count"
    echo "  - FSwatch processes: $fswatch_count"

    pkill -f "claude-tmux-monitor.sh" 2>/dev/null
    pkill -f "fswatch.*notifications" 2>/dev/null

    # Wait a moment for processes to die
    sleep 0.5

    # Force kill if still running
    pkill -9 -f "claude-tmux-monitor.sh" 2>/dev/null
    pkill -9 -f "fswatch.*notifications" 2>/dev/null

    echo "All monitor processes stopped"
  else
    echo "No monitor processes found"
  fi

  # Clean up PID file regardless
  if [[ -f "$PID_FILE" ]]; then
    rm -f "$PID_FILE"
  fi
}

status() {
  local monitor_pids=$(pgrep -f "claude-tmux-monitor.sh" | tr '\n' ' ')
  local fswatch_pids=$(pgrep -f "fswatch.*notifications" | tr '\n' ' ')

  if [[ -n "$monitor_pids" || -n "$fswatch_pids" ]]; then
    echo "Monitor is running:"
    if [[ -n "$monitor_pids" ]]; then
      echo "  - Monitor scripts (PIDs: $monitor_pids)"
    fi
    if [[ -n "$fswatch_pids" ]]; then
      echo "  - FSwatch processes (PIDs: $fswatch_pids)"
    fi

    if [[ -f "$PID_FILE" ]]; then
      local tracked_pid=$(cat "$PID_FILE")
      if ps -p "$tracked_pid" > /dev/null 2>&1; then
        echo "  - Tracked PID: $tracked_pid ✓"
      else
        echo "  - Tracked PID: $tracked_pid (stale)"
      fi
    fi
    return 0
  else
    echo "Monitor is not running"
    if [[ -f "$PID_FILE" ]]; then
      echo "  (stale PID file exists)"
    fi
    return 1
  fi
}

restart() {
  stop
  sleep 1
  start
}

logs() {
  if [[ -f "$LOG_FILE" ]]; then
    tail -f "$LOG_FILE"
  else
    echo "No log file found at $LOG_FILE"
  fi
}

clean() {
  echo "Cleaning up monitor files..."

  # Clean notification files
  if [[ -d "$NOTIFICATION_DIR" ]]; then
    local count=$(find "$NOTIFICATION_DIR" -type f ! -name ".tmp.*" ! -name "*.log" 2>/dev/null | wc -l)
    rm -rf "$NOTIFICATION_DIR"/* 2>/dev/null
    echo "  - Cleared $count notification file(s)"
  fi

  # Clean log file
  if [[ -f "$LOG_FILE" ]]; then
    local size=$(du -h "$LOG_FILE" | awk '{print $1}')
    rm -f "$LOG_FILE"
    echo "  - Cleared log file ($size)"
  fi

  # Clean PID file
  if [[ -f "$PID_FILE" ]]; then
    rm -f "$PID_FILE"
    echo "  - Cleared PID file"
  fi

  # Clean window emojis from all tmux windows
  if command -v tmux &> /dev/null && [[ -n "$TMUX" ]]; then
    local cleaned=0
    for wid in $(tmux list-windows -F '#{window_id}' 2>/dev/null); do
      local wname=$(tmux display-message -p -t "$wid" '#{window_name}' 2>/dev/null)
      local clean_name=$(echo "$wname" | sed 's/ ⚙️$//' | sed 's/ 💬$//' | sed 's/ ✅$//')
      if [[ "$clean_name" != "$wname" ]]; then
        tmux rename-window -t "$wid" "$clean_name" 2>/dev/null
        cleaned=$((cleaned + 1))
      fi
      # Also clear @workmux_status option
      tmux set-option -wu -t "$wid" @workmux_status 2>/dev/null
    done
    if [[ $cleaned -gt 0 ]]; then
      echo "  - Cleaned $cleaned window name(s)"
    fi
  fi

  echo "Cleanup complete"
}

case "$1" in
  start)
    start
    ;;
  stop)
    stop
    ;;
  restart)
    restart
    ;;
  status)
    status
    ;;
  logs)
    logs
    ;;
  clean)
    clean
    ;;
  *)
    echo "Usage: $0 {start|stop|restart|status|logs|clean}"
    exit 1
    ;;
esac

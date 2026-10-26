#!/bin/bash
#
# Creates a macOS RAM disk and symlinks Claude Code's entire projects
# directory into it, so that MCP tool responses (which may contain customer
# data) never hit persistent storage. Data is lost on reboot — that's the
# point.
#
# Usage:
#   ./setup-ramdisk.sh [size_mb]
#
# Default size is 256 MB. Run this once after each reboot, before starting
# Claude Code for any project.

set -euo pipefail

SIZE_MB="${1:-256}"
RAMDISK_NAME="claude-volatile"
PROJECTS_DIR="$HOME/.claude/projects"

# Check if the RAM disk is already mounted and symlink is in place
if mount | grep -q "/Volumes/$RAMDISK_NAME" && [ -L "$PROJECTS_DIR" ]; then
  echo "RAM disk /Volumes/$RAMDISK_NAME already mounted and symlink in place."
  echo "To check usage:     df -h /Volumes/$RAMDISK_NAME"
  exit 0
elif mount | grep -q "/Volumes/$RAMDISK_NAME"; then
  echo "RAM disk /Volumes/$RAMDISK_NAME already mounted."
else
  SECTORS=$(( SIZE_MB * 2048 ))
  DEVICE=$(hdiutil attach -nomount "ram://$SECTORS")
  DEVICE=$(echo "$DEVICE" | xargs)  # trim whitespace
  diskutil erasevolume HFS+ "$RAMDISK_NAME" "$DEVICE" > /dev/null
  echo "Created ${SIZE_MB}MB RAM disk at /Volumes/$RAMDISK_NAME"
fi

RAMDISK_PROJECTS="/Volumes/$RAMDISK_NAME/projects"
mkdir -p "$RAMDISK_PROJECTS"

# If the projects dir exists and is NOT already a symlink, move its contents
if [ -d "$PROJECTS_DIR" ] && [ ! -L "$PROJECTS_DIR" ]; then
  echo "Moving existing projects cache to RAM disk..."
  cp -a "$PROJECTS_DIR/." "$RAMDISK_PROJECTS/" 2>/dev/null || true
  rm -rf "$PROJECTS_DIR"
fi

# Create the symlink
if [ -L "$PROJECTS_DIR" ]; then
  CURRENT_TARGET=$(readlink "$PROJECTS_DIR")
  if [ "$CURRENT_TARGET" = "$RAMDISK_PROJECTS" ]; then
    echo "Symlink already in place."
  else
    echo "Updating symlink: $CURRENT_TARGET -> $RAMDISK_PROJECTS"
    rm "$PROJECTS_DIR"
    ln -s "$RAMDISK_PROJECTS" "$PROJECTS_DIR"
  fi
else
  mkdir -p "$(dirname "$PROJECTS_DIR")"
  ln -s "$RAMDISK_PROJECTS" "$PROJECTS_DIR"
  echo "Symlinked projects directory to RAM disk."
fi

echo ""
echo "Done. Claude Code session data for all projects now lives in RAM only."
echo "It will be lost on reboot or when the RAM disk is ejected."
echo ""
echo "To eject manually:  diskutil eject /Volumes/$RAMDISK_NAME"
echo "To check usage:     df -h /Volumes/$RAMDISK_NAME"

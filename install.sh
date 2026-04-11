#!/bin/bash
# claude-code-statusline installer
# Copies statusline.sh to ~/.claude/scripts/ and patches settings.json

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
TARGET_DIR="$HOME/.claude/scripts"
TARGET_FILE="$TARGET_DIR/statusline.sh"
SETTINGS_FILE="$HOME/.claude/settings.json"
AUTO_YES=false

# Parse flags
for arg in "$@"; do
  case "$arg" in
    --yes|-y) AUTO_YES=true ;;
  esac
done

echo "claude-code-statusline installer"
echo "================================"
echo ""

# Check dependencies
if ! command -v python3 &>/dev/null; then
  echo "Error: python3 is required but not found."
  exit 1
fi

# Show what will happen
echo "This will:"
echo "  1. Copy statusline.sh to $TARGET_DIR/"
if [ -f "$TARGET_FILE" ]; then
  echo "     (existing file will be backed up to statusline.sh.bak)"
fi
echo "  2. Add statusLine config to $SETTINGS_FILE"
echo ""
if [ "$AUTO_YES" = false ]; then
  read -rp "Continue? [y/N] " confirm
  if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
    echo "Cancelled."
    exit 0
  fi
fi

# Create target directory
mkdir -p "$TARGET_DIR"

# Back up existing script
if [ -f "$TARGET_FILE" ]; then
  cp "$TARGET_FILE" "${TARGET_FILE}.bak"
  echo "Backed up existing statusline.sh to statusline.sh.bak"
fi

# Copy or download statusline.sh
REPO_URL="https://raw.githubusercontent.com/disconnect13/claude-code-statusline/main/statusline.sh"
if [ -f "$SCRIPT_DIR/statusline.sh" ]; then
  cp "$SCRIPT_DIR/statusline.sh" "$TARGET_FILE"
else
  echo "Downloading statusline.sh from GitHub..."
  curl -fsSL "$REPO_URL" -o "$TARGET_FILE"
fi
chmod +x "$TARGET_FILE"
echo "Installed statusline.sh to $TARGET_DIR/"

# Patch settings.json
if [ ! -f "$SETTINGS_FILE" ]; then
  # Create minimal settings.json
  echo '{}' > "$SETTINGS_FILE"
  echo "Created $SETTINGS_FILE"
fi

python3 -c "
import json, sys

settings_path = '$SETTINGS_FILE'
target_script = '$TARGET_FILE'

with open(settings_path) as f:
    settings = json.load(f)

settings['statusLine'] = {
    'type': 'command',
    'command': target_script
}

with open(settings_path, 'w') as f:
    json.dump(settings, f, indent=2)
    f.write('\n')

print(f'Updated {settings_path} with statusLine config')
"

echo ""
echo "Done! Restart Claude Code to see the status bar."
echo ""
echo "Optional: Install ccusage for token tracking fallback:"
echo "  npm install -g ccusage"

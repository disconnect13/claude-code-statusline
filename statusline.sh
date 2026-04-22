#!/bin/bash
# claude-code-statusline — Rich terminal status bar for Claude Code
# https://github.com/disconnect13/claude-code-statusline
#
# Shows: token usage %, context window %, agent ecosystem, weekly limits
#
# Default fallback limit (250M) is calibrated for Claude Max 20x.
# Use CLAUDE_PLAN=pro|max5|max20|max20_buffered to switch presets,
# or CLAUDE_TOKEN_LIMIT for an explicit override.
# Note: the 5hr and weekly bars are already plan-aware via stdin
# rate_limits (from the Anthropic API). These vars only affect the
# ccusage fallback path (older Claude Code / offline).
#
# Claude Code invokes this script after each assistant message,
# permission change, or vim toggle (event-driven, debounced 300ms).
#
# Dynamic values (real-time per invocation):
#   - Context window %  (from stdin JSON)
#   - Subagent count    (from transcript file)
#   - Rate limit %      (from stdin JSON rate_limits, fallback to ccusage cache)
#   - Weekly (7-day) %  (from stdin JSON rate_limits.seven_day)

VERSION="1.2.0"

# --- Help / Version flags ---
case "${1:-}" in
  --help|-h)
    cat <<'USAGE'
Usage: statusline.sh [OPTIONS]

Claude Code status line script. Reads JSON from stdin (provided by Claude Code)
and outputs an ANSI-colored status bar.

Options:
  --help, -h       Show this help message
  --version, -v    Show version number

Environment variables:
  CLAUDE_PLAN             Plan preset: pro|max5|max20|max20_buffered (default: max20)
  CLAUDE_TOKEN_LIMIT      Explicit 5-hour token limit (overrides CLAUDE_PLAN)
  CLAUDE_BUILTIN_AGENTS   Number of built-in agent types (default: 4)

Note: the 5hr and weekly bars read stdin rate_limits from Claude Code,
which is already plan-aware. CLAUDE_PLAN / CLAUDE_TOKEN_LIMIT only
govern the ccusage fallback path (offline / older Claude Code).

Install: Add to ~/.claude/settings.json:
  { "statusLine": { "type": "command", "command": "~/.claude/scripts/statusline.sh" } }
USAGE
    exit 0
    ;;
  --version|-v)
    echo "claude-code-statusline v${VERSION}"
    exit 0
    ;;
esac

# --- Check python3 availability ---
if ! command -v python3 &>/dev/null; then
  echo "statusline: python3 required"
  exit 1
fi

# --- Portable stat helper (macOS + Linux) ---
file_mtime() {
  stat -c %Y "$1" 2>/dev/null || stat -f %m "$1" 2>/dev/null || echo 0
}

# --- Cache config ---
CACHE_FILE="/tmp/claude-statusline-token-cache.txt"
LOCK_FILE="/tmp/claude-statusline-refresh.lock"
CACHE_TTL=30

# Read stdin payload from Claude Code
STDIN_PAYLOAD=$(cat)

# Extract context window usage, session agent count, and rate limits from stdin JSON
PARSED=$(echo "$STDIN_PAYLOAD" | python3 -c "
import json, sys
try:
    data = json.load(sys.stdin)
    pct = data.get('context_window', {}).get('used_percentage')
    ctx = f'{pct:.0f}' if pct is not None else ''
    # Rate limits from stdin (real-time, no cache needed)
    rl = data.get('rate_limits', {}).get('five_hour', {})
    rl_pct = rl.get('used_percentage')
    rl_resets = rl.get('resets_at')
    rl_str = ''
    if rl_pct is not None:
        import time
        remaining_sec = max(0, int(rl_resets or 0) - int(time.time())) if rl_resets else 0
        remaining_min = remaining_sec // 60
        rl_str = f'{rl_pct:.1f}|{remaining_min}'
    # Weekly (7-day) rate limit from stdin
    wk = data.get('rate_limits', {}).get('seven_day', {})
    wk_pct = wk.get('used_percentage')
    wk_str = f'{wk_pct:.1f}' if wk_pct is not None else ''
    # Count subagents: total spawned + currently running
    tp = data.get('transcript_path', '')
    spawned = 0
    completed = 0
    if tp:
        import json as j2
        try:
            with open(tp) as f:
                for line in f:
                    s = line.strip()
                    if '\"progress\"' in s:
                        continue
                    if '\"Agent\"' in s and '\"tool_use\"' in s:
                        try:
                            content = j2.loads(s).get('message', {}).get('content', [])
                            if isinstance(content, list):
                                spawned += sum(1 for b in content if isinstance(b, dict) and b.get('type') == 'tool_use' and b.get('name') == 'Agent')
                        except:
                            pass
                    elif 'agentId' in s and '\"tool_result\"' in s:
                        try:
                            content = j2.loads(s).get('message', {}).get('content', [])
                            if isinstance(content, list):
                                for b in content:
                                    if not isinstance(b, dict) or b.get('type') != 'tool_result':
                                        continue
                                    c = b.get('content', '')
                                    txt = ''
                                    if isinstance(c, list):
                                        txt = ' '.join(item.get('text', '') if isinstance(item, dict) else str(item) for item in c)
                                    elif isinstance(c, str):
                                        txt = c
                                    if 'agentId' in txt:
                                        completed += 1
                        except:
                            pass
        except:
            pass
    running = max(0, spawned - completed)
    print(f'{ctx}|{spawned}|{running}|{rl_str}|{wk_str}')
except:
    print('|0|0||')
" 2>/dev/null)

IFS='|' read -r CTX_PCT SESSION_AGENTS RUNNING_AGENTS RL_PCT RL_REMAINING WK_PCT <<< "$PARSED"

# --- Unicode characters (printf hex bytes: portable across bash 3.2/macOS) ---
BRAIN=$(printf '\xf0\x9f\xa7\xa0')   # 🧠 U+1F9E0
ROBOT=$(printf '\xf0\x9f\xa4\x96')   # 🤖 U+1F916
DOT=$(printf '\xc2\xb7')             # · U+00B7
HOURGLASS=$(printf '\xe2\x8f\xb3')   # ⏳ U+23F3

# --- Color palette (muted, dark-theme friendly) ---
DIM=$'\033[2m'
RST=$'\033[0m'
GRN=$'\033[38;5;108m'   # dark sea green
YLW=$'\033[38;5;180m'   # soft gold
RED=$'\033[38;5;174m'   # dusty rose
CRL=$'\033[38;5;209m'   # soft coral (active state)

# --- Context window part ---
CTX_PART=""
if [ -n "$CTX_PCT" ] && [ "$CTX_PCT" != "" ]; then
  if [ "$CTX_PCT" -ge 80 ] 2>/dev/null; then
    CTX_CLR="$RED"
  elif [ "$CTX_PCT" -ge 50 ] 2>/dev/null; then
    CTX_CLR="$YLW"
  else
    CTX_CLR="$GRN"
  fi
  CTX_PART=" ${DIM}|${RST} ${BRAIN} ${CTX_CLR}${CTX_PCT}%${RST}"
fi

# --- System agent total (cached 5min) ---
AGENT_TOTAL_CACHE="/tmp/claude-statusline-agent-total.txt"
AGENT_TOTAL_TTL=300
# shellcheck disable=SC2034
# BUILTIN_AGENTS is read by python3 subprocess via os.environ
BUILTIN_AGENTS="${CLAUDE_BUILTIN_AGENTS:-4}"
SYSTEM_AGENTS=""
if [ -f "$AGENT_TOTAL_CACHE" ]; then
  CACHE_AGE_AT=$(( $(date +%s) - $(file_mtime "$AGENT_TOTAL_CACHE") ))
  if [ "$CACHE_AGE_AT" -lt "$AGENT_TOTAL_TTL" ]; then
    SYSTEM_AGENTS=$(cat "$AGENT_TOTAL_CACHE")
  fi
fi
if [ -z "$SYSTEM_AGENTS" ]; then
  SYSTEM_AGENTS=$(python3 -c "
import json, os, glob
try:
    plugins_path = os.path.expanduser('~/.claude/plugins/installed_plugins.json')
    settings_path = os.path.expanduser('~/.claude/settings.json')
    total = 0
    if os.path.exists(plugins_path) and os.path.exists(settings_path):
        with open(plugins_path) as f:
            data = json.load(f)
        with open(settings_path) as f:
            enabled = json.load(f).get('enabledPlugins', {})
        for pid, entries in data.get('plugins', {}).items():
            if not enabled.get(pid, True):
                continue
            path = entries[0].get('installPath', '') if entries else ''
            d = os.path.join(path, 'agents')
            if os.path.isdir(d):
                total += len(glob.glob(os.path.join(d, '*.md')))
    total += int(os.environ.get('CLAUDE_BUILTIN_AGENTS', '5'))
    print(total)
except:
    print(os.environ.get('CLAUDE_BUILTIN_AGENTS', '5'))
" 2>/dev/null)
  echo "$SYSTEM_AGENTS" > "$AGENT_TOTAL_CACHE"
fi

# --- Deduplicated total: custom + project agents, minus non-agent docs and plugin dupes ---
TOTAL_AGENTS=$(python3 -c "
import os, glob

# Collect plugin agent basenames (already counted in SYSTEM_AGENTS)
plugin_names = set()
try:
    import json
    plugins_path = os.path.expanduser('~/.claude/plugins/installed_plugins.json')
    settings_path = os.path.expanduser('~/.claude/settings.json')
    if os.path.exists(plugins_path) and os.path.exists(settings_path):
        with open(plugins_path) as f:
            data = json.load(f)
        with open(settings_path) as f:
            enabled = json.load(f).get('enabledPlugins', {})
        for pid, entries in data.get('plugins', {}).items():
            if not enabled.get(pid, True):
                continue
            path = entries[0].get('installPath', '') if entries else ''
            d = os.path.join(path, 'agents')
            if os.path.isdir(d):
                for a in glob.glob(os.path.join(d, '*.md')):
                    plugin_names.add(os.path.basename(a))
except Exception:
    pass

# Custom agents: exclude protocol/config docs and plugin duplicates
custom = 0
agents_dir = os.path.expanduser('~/.claude/agents')
if os.path.isdir(agents_dir):
    for f in glob.glob(os.path.join(agents_dir, '*.md')):
        name = os.path.basename(f)
        if 'protocol' in name or name in plugin_names:
            continue
        custom += 1

# Project-level agents (e.g. ./agents/**/\*.md, excluding pipelines/)
project = 0
if os.path.isdir('./agents'):
    for f in glob.glob('./agents/**/*.md', recursive=True):
        if '/pipelines/' not in f:
            project += 1

print(${SYSTEM_AGENTS:-0} + custom + project)
" 2>/dev/null)

# --- Subagent part: running-spawned-total ---
AGENT_SPAWNED="${SESSION_AGENTS:-0}"
AGENT_RUNNING="${RUNNING_AGENTS:-0}"
if [ "$AGENT_RUNNING" -gt 0 ] 2>/dev/null; then
  ECO_PART=" ${DIM}|${RST} ${ROBOT} ${CRL}${AGENT_RUNNING}${RST}${DIM}${DOT}${RST}${AGENT_SPAWNED}${DIM}${DOT}${RST}${TOTAL_AGENTS}"
else
  ECO_PART=" ${DIM}|${RST} ${ROBOT} ${AGENT_SPAWNED}${DIM}${DOT}${RST}${TOTAL_AGENTS}"
fi

# --- Token usage bar renderer ---
render_bar() {
  local pct_raw="$1"
  local remaining_min="$2"
  python3 -c "
pct = float('$pct_raw')
remaining_min = int('$remaining_min')
filled = min(int(pct / 20), 5)
grn, ylw, red, dim, rst = '\033[38;5;108m', '\033[38;5;180m', '\033[38;5;174m', '\033[2m', '\033[0m'
color = red if pct >= 80 else (ylw if pct >= 60 else grn)
bar = f'{dim}{chr(0x2588) * filled}{chr(0x2591) * (5 - filled)}{rst}'
if remaining_min >= 60:
    time_left = f'{remaining_min // 60}h{remaining_min % 60:02d}m'
else:
    time_left = f'{remaining_min}m'
print(f'{color}\u26a1 {pct:.0f}%{rst} {bar} {time_left}')
" 2>/dev/null
}

# --- ccusage fallback renderer (shared logic) ---
render_ccusage() {
  ccusage blocks --active --json --offline 2>/dev/null | python3 -c "
import json, sys, os
data = json.load(sys.stdin)
blocks = data.get('blocks', [])
if not blocks:
    print('no active block')
    sys.exit(0)
b = blocks[0]
used = b.get('totalTokens', 0)
remaining_min = b.get('projection', {}).get('remainingMinutes', 0)
PRESETS = {'pro': 12500000, 'max5': 62500000, 'max20': 250000000, 'max20_buffered': 833000000}
explicit = os.environ.get('CLAUDE_TOKEN_LIMIT')
plan = os.environ.get('CLAUDE_PLAN', 'max20').strip().lower()
limit = int(explicit) if explicit else PRESETS.get(plan, 250000000)
pct = (used / limit * 100) if limit > 0 else 0
filled = min(int(pct / 20), 5)
grn, ylw, red, dim, rst = '\033[38;5;108m', '\033[38;5;180m', '\033[38;5;174m', '\033[2m', '\033[0m'
color = red if pct >= 80 else (ylw if pct >= 60 else grn)
bar = f'{dim}{chr(0x2588) * filled}{chr(0x2591) * (5 - filled)}{rst}'
if remaining_min >= 60:
    time_left = f'{remaining_min // 60}h{remaining_min % 60:02d}m'
else:
    time_left = f'{remaining_min}m'
print(f'{color}\u26a1 {pct:.0f}%{rst} {bar} {time_left}')
" 2>/dev/null
}

# --- Token usage: prefer stdin rate_limits, fallback to ccusage ---
TOKEN_PART=""
if [ -n "$RL_PCT" ] && [ "$RL_PCT" != "" ]; then
  TOKEN_PART=$(render_bar "$RL_PCT" "${RL_REMAINING:-0}")
fi

if [ -z "$TOKEN_PART" ]; then
  TOKEN_PART="$HOURGLASS"
  if [ -f "$CACHE_FILE" ]; then
    TOKEN_PART=$(cat "$CACHE_FILE")
    CACHE_AGE=$(( $(date +%s) - $(file_mtime "$CACHE_FILE") ))
    if [ "$CACHE_AGE" -ge "$CACHE_TTL" ]; then
      # Stale cache: trigger async refresh (if not already running)
      if ! [ -f "$LOCK_FILE" ] || [ $(( $(date +%s) - $(file_mtime "$LOCK_FILE") )) -gt 45 ]; then
        touch "$LOCK_FILE"
        (
          trap 'rm -f "$LOCK_FILE"' EXIT
          OUTPUT=$(render_ccusage)
          [ -n "$OUTPUT" ] && echo "$OUTPUT" > "$CACHE_FILE"
        ) &
        disown
      fi
    fi
  else
    # No cache: synchronous first fetch
    if command -v ccusage &>/dev/null; then
      OUTPUT=$(render_ccusage)
      [ -n "$OUTPUT" ] && TOKEN_PART="$OUTPUT" && echo "$OUTPUT" > "$CACHE_FILE"
    fi
  fi
fi

# --- Weekly (7-day) progress bar ---
WEEKLY_PART=""
if [ -n "$WK_PCT" ] && [ "$WK_PCT" != "" ]; then
  WEEKLY_PART=$(python3 -c "
pct = float('$WK_PCT')
filled = min(int(pct / 20), 5)
grn, ylw, red, dim, rst = '\033[38;5;108m', '\033[38;5;180m', '\033[38;5;174m', '\033[2m', '\033[0m'
color = red if pct >= 80 else (ylw if pct >= 60 else grn)
bar = f'{dim}{chr(0x2588) * filled}{chr(0x2591) * (5 - filled)}{rst}'
print(f'{color}\U0001f4c5{rst} {bar} {color}{pct:.0f}%{rst}')
" 2>/dev/null)
  if [ -n "$WEEKLY_PART" ]; then
    WEEKLY_PART=" ${DIM}|${RST} ${WEEKLY_PART}"
  fi
fi

echo "${TOKEN_PART}${CTX_PART}${ECO_PART}${WEEKLY_PART}"

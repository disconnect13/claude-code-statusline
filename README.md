# Claude Code Status Line

A rich terminal status bar for [Claude Code](https://docs.anthropic.com/en/docs/claude-code) that shows token usage, context window, agent ecosystem, and weekly limits at a glance.

![Claude Code Status Line](StatusLineClaudeCodeScreenshot.png)

**Built for Claude Max 20x plan.** The default token limit (250M) was manually calibrated through testing on the Max 20x plan. If you're on a different plan, override via the `CLAUDE_TOKEN_LIMIT` environment variable.

## What You Get

| Segment | Description |
|---------|-------------|
| **Token Usage** | 5-hour window percentage with 5-block visual bar + time remaining |
| **Context Window** | Percentage used, color-coded green / yellow / red |
| **Agent Ecosystem** | Running / session-spawned / total agents |
| **Weekly Usage** | 7-day limit percentage with visual bar |

All data is pulled in real-time from Claude Code's stdin JSON payload. No polling, no external API calls.

## Requirements

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) (CLI or desktop)
- `bash`
- `python3`
- (Optional) [`ccusage`](https://github.com/ryoppippi/ccusage) for token data fallback when stdin rate limits are unavailable

## Install

### One-liner

```bash
git clone https://github.com/disconnect13/claude-code-statusline.git
cd claude-code-statusline && bash install.sh
```

### Manual

```bash
mkdir -p ~/.claude/scripts
cp statusline.sh ~/.claude/scripts/statusline.sh
chmod +x ~/.claude/scripts/statusline.sh
```

Then add to `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "/full/path/to/home/.claude/scripts/statusline.sh"
  }
}
```

Replace `/full/path/to/home` with your actual home directory (e.g., `/Users/yourname` on macOS or `/home/yourname` on Linux).

Restart Claude Code to see the status bar.

## How It Works

Claude Code invokes the script after each assistant message, passing a JSON payload on stdin with `context_window`, `rate_limits`, and `transcript_path` data. The script parses this with python3 and renders ANSI-colored output.

Token data comes from stdin's `rate_limits.five_hour` when available. If not present (older Claude Code versions or certain configurations), falls back to the `ccusage` CLI with a 30-second cache TTL and async background refresh so the status bar never blocks.

## Customization

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `CLAUDE_TOKEN_LIMIT` | `250000000` | 5-hour token limit for your plan (default = Max 20x, manually verified) |
| `CLAUDE_BUILTIN_AGENTS` | `5` | Number of built-in agent types in total count |

### Color Palette

The status bar uses a muted, dark-theme-friendly palette:

| Color | ANSI 256 | Use |
|-------|----------|-----|
| Dark Sea Green | 108 | Healthy / low usage |
| Soft Gold | 180 | Caution / medium usage |
| Dusty Rose | 174 | Alert / high usage |
| Soft Coral | 209 | Active state (running agents) |

Edit the color variables near the top of `statusline.sh` to customize.

### Thresholds

- **Green**: 0-49% usage
- **Yellow**: 50-79% usage
- **Red**: 80%+ usage

## Uninstall

```bash
rm ~/.claude/scripts/statusline.sh
```

Remove the `statusLine` key from `~/.claude/settings.json`.

## Platform Support

- **macOS**: Fully supported
- **Linux**: Fully supported (portable `stat` handling)
- **Windows (WSL)**: Should work under WSL with bash and python3

## License

[MIT](LICENSE)

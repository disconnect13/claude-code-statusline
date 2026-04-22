<p align="center">
  <img src=".github/assets/claude-code-statusline_1200x630.png" width="700" alt="Claude Code Status Line in action" />
</p>

<h1 align="center">Claude Code Status Line</h1>

<p align="center">
  The only Claude Code statusline that tracks your entire agent ecosystem.<br/>
  Pure stdin. Zero polling. Zero daemons.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-supported-brightgreen?style=flat-square" alt="macOS" />
  <img src="https://img.shields.io/badge/Linux-supported-brightgreen?style=flat-square" alt="Linux" />
  <img src="https://img.shields.io/github/license/disconnect13/claude-code-statusline?style=flat-square&v=2" alt="License" />
  <img src="https://img.shields.io/github/stars/disconnect13/claude-code-statusline?style=flat-square&v=2" alt="Stars" />
</p>

---

What you see at a glance:

```
⚡ 47% ██░░░ 1h37m │ 🧠 14% │ 🤖 4·5·46 │ 📅 ██░░░ 47%
```

Token burn rate, time remaining, context window, agent count (running/spawned/total), and weekly usage. All from Claude Code's native stdin payload, no API calls.

## What You Get

| Segment | What it shows |
|---------|---------------|
| **Agent Ecosystem** | Running now / spawned this session / total available |
| **Token Usage** | 5-hour window percentage with visual bar + time remaining |
| **Context Window** | Percentage used, color-coded green / yellow / red |
| **Weekly Usage** | 7-day limit percentage with visual bar |

No external API calls. No background processes. No daemons.

## Quick Start

```bash
curl -fsSL https://raw.githubusercontent.com/disconnect13/claude-code-statusline/main/install.sh | bash -s -- --yes
```

Prefer to review before running? Clone instead:

```bash
git clone https://github.com/disconnect13/claude-code-statusline.git
cd claude-code-statusline && bash install.sh
```

Restart Claude Code. The status bar appears immediately.

### Manual Install

```bash
mkdir -p ~/.claude/scripts
cp statusline.sh ~/.claude/scripts/statusline.sh
chmod +x ~/.claude/scripts/statusline.sh
```

Add to `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "/full/path/to/.claude/scripts/statusline.sh"
  }
}
```

Replace `/full/path/to` with your actual home directory path.

## Why This Exists

Claude Code doesn't show you how many agents are running, which ones finished, or how large your agent ecosystem is. It hides your token burn rate, rate limit proximity, and context window usage.

You're flying blind. This fixes that.

## How It Works

Claude Code invokes the script after each assistant message, passing a JSON payload on stdin with `context_window`, `rate_limits`, and `transcript_path` data. The script parses this with python3 and renders ANSI-colored output.

Token data comes from stdin's `rate_limits.five_hour` when available. If not present (older Claude Code versions or certain configurations), falls back to the `ccusage` CLI with a 30-second cache TTL and async background refresh so the status bar never blocks.

### How Agent Tracking Works

The status line shows three numbers for your agent ecosystem: **running / spawned / total**.

- **Running**: agents actively executing right now (spawned minus completed, parsed from your session transcript)
- **Spawned**: total Agent tool calls in the current session
- **Total**: your full agent ecosystem (built-in Claude Code agents + plugin agents + custom agents from `~/.claude/agents/`)

This works with any Claude Code setup. If you use subagents (Agent tool), running and spawned counts update in real time. The total reflects everything available in your environment.

## Comparison

| Feature | Default Claude Code | This statusline |
|---------|-------------------|-----------------|
| Token burn rate | Hidden | Percentage + time remaining |
| Context window | Hidden | Color-coded percentage |
| Weekly limit | Hidden | Percentage with visual bar |
| Agent tracking | None | Running / spawned / total |
| Daemons required | N/A | Zero |
| Dependencies | N/A | bash + python3 |

## Customization

### Plan tiers

The 5-hour and weekly bars are **already plan-aware**: Claude Code sends pre-calculated `used_percentage` values from the Anthropic API via stdin, so the bars reflect your actual plan regardless of the variables below. You only need these if you rely on the `ccusage` fallback path (older Claude Code versions or offline use).

| Plan             | `CLAUDE_PLAN`       | 5-hour tokens |
|------------------|---------------------|---------------|
| Claude Pro       | `pro`               | 12,500,000    |
| Claude Max x5    | `max5`              | 62,500,000    |
| Claude Max x20   | `max20` (default)   | 250,000,000   |
| Max x20 buffered | `max20_buffered`    | 833,000,000   |

Switch plans with a one-line edit in `~/.claude/settings.json`:

```json
"env": {
  "CLAUDE_PLAN": "max5"
}
```

Or set an exact token count with `CLAUDE_TOKEN_LIMIT` (overrides `CLAUDE_PLAN`).

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `CLAUDE_PLAN` | `max20` | Plan preset. Accepts `pro`, `max5`, `max20`, `max20_buffered`. Drives the fallback limit when `CLAUDE_TOKEN_LIMIT` is unset. |
| `CLAUDE_TOKEN_LIMIT` | `250000000` | Explicit 5-hour token limit in raw tokens. Overrides `CLAUDE_PLAN`. Default matches Max x20. |
| `CLAUDE_BUILTIN_AGENTS` | `4` | Number of built-in agent types in total count. |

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

## Requirements

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) (CLI or desktop)
- `bash`
- `python3`
- (Optional) [`ccusage`](https://github.com/ryoppippi/ccusage) for token data fallback when stdin rate limits are unavailable

## Uninstall

```bash
rm ~/.claude/scripts/statusline.sh
```

Remove the `statusLine` key from `~/.claude/settings.json`.

## Platform Support

- **macOS**: Fully supported
- **Linux**: Fully supported (portable `stat` handling)
- **Windows (WSL)**: Should work under WSL with bash and python3

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

## License

[MIT](LICENSE)

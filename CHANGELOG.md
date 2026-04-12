# Changelog

## [1.0.1] - 2026-04-12

### Fixed
- Portable Unicode rendering for macOS default bash 3.2 (contributed by @opepin)
- Context window percentage now displays with color (green/yellow/red) as intended
- Resolved ShellCheck CI warnings for unused variable false positives

## [1.0.0] - 2026-04-11

### Added
- Initial release
- Token usage percentage with 5-block visual bar and time remaining
- Context window percentage with color-coded thresholds (green/yellow/red)
- Agent ecosystem display: running, session-spawned, and total agent counts
- Weekly (7-day) usage percentage with visual bar
- Real-time data from Claude Code stdin JSON payload
- Fallback to ccusage CLI for token data when stdin unavailable
- Async cache refresh with 30-second TTL (no blocking)
- Cross-platform support (macOS + Linux)
- One-command installer with settings.json patching
- Customizable via environment variables

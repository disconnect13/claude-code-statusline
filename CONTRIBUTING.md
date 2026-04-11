# Contributing

Thanks for your interest in improving claude-code-statusline.

## Before You Start

Open an issue first. Describe the problem or feature so we can align before you write code.

## Development

1. Fork the repo
2. Create a feature branch (`feat/your-feature` or `fix/your-fix`)
3. Make your changes to `statusline.sh`
4. Run `shellcheck statusline.sh` locally (CI will also check)
5. Test on macOS and/or Linux if possible
6. Open a pull request against `main`

## Guidelines

- Keep it simple. This is a bash script with a clear job.
- No external dependencies beyond bash and python3.
- Test with both Claude Code CLI and desktop app if you can.
- Use conventional commit messages (`feat:`, `fix:`, `docs:`, `refactor:`).

## Reporting Bugs

Use the [bug report template](https://github.com/disconnect13/claude-code-statusline/issues/new?template=bug_report.md). Include your OS, Claude Code version, and the raw stdin JSON if possible.

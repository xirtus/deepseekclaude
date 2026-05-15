# deepseekclaude

**Run Claude Code with DeepSeek as the model backend.**

This project provides a one-command installer that wires up
[Claude Code](https://docs.anthropic.com/en/docs/claude-code) (Anthropic's
official CLI agent) to use [DeepSeek](https://platform.deepseek.com) models
via DeepSeek's Anthropic-compatible API endpoint.

## Quick Install

```bash
export DEEPSEEK_API_KEY="sk-your-key-here"
curl -fsSL https://raw.githubusercontent.com/YOUR_USER/deepseekclaude/master/install.sh | bash
```

Then launch:

```bash
deepseekclaude
```

## What It Does

1. Installs `@anthropic-ai/claude-code` globally via npm
2. Creates a dedicated config directory at `~/.claude-deepseek/`
3. Writes environment overrides that point Claude Code at DeepSeek's API
4. Installs a `deepseekclaude` wrapper script in `~/.local/bin/`
5. Adds optional shell aliases (`dsclaude`, `dsc`)

## Requirements

- **Node.js** ≥ 18
- **npm**
- A **DeepSeek API key** — get one at [platform.deepseek.com](https://platform.deepseek.com)

## Manual Setup

If you prefer to configure by hand:

```bash
# 1. Install Claude Code
npm install -g @anthropic-ai/claude-code

# 2. Set environment variables (add to ~/.bashrc or ~/.zshrc)
export ANTHROPIC_BASE_URL="https://api.deepseek.com/anthropic"
export ANTHROPIC_AUTH_TOKEN="sk-your-deepseek-key"
export ANTHROPIC_API_KEY="sk-your-deepseek-key"
export ANTHROPIC_MODEL="deepseek-chat"
export ANTHROPIC_DEFAULT_HAIKU_MODEL="deepseek-chat"
export CLAUDE_CODE_EFFORT_LEVEL="max"
export CLAUDE_CODE_DISABLE_EXPERIMENTAL_BETAS="1"
```

## Models

| Role | Default | Alternatives |
|---|---|---|
| Primary / Opus / Sonnet | `deepseek-chat` | `deepseek-reasoner` |
| Haiku / Sub-agent | `deepseek-chat` | `deepseek-chat` |

Override at runtime:

```bash
DEEPSEEK_MODEL=deepseek-reasoner deepseekclaude
```

## How It Works

DeepSeek exposes an Anthropic Messages API-compatible endpoint at
`https://api.deepseek.com/anthropic`. Claude Code speaks the Anthropic
protocol natively — by setting `ANTHROPIC_BASE_URL` and providing a DeepSeek
API key as the auth token, requests are transparently routed to DeepSeek's
infrastructure instead of Anthropic's.

## Uninstall

```bash
rm -rf ~/.claude-deepseek ~/.local/bin/deepseekclaude
npm uninstall -g @anthropic-ai/claude-code
# Remove aliases from ~/.bashrc / ~/.zshrc (search for "# deepseekclaude")
```

## License

MIT

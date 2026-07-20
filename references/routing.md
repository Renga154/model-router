# Routing table

Single source of truth for tier → delegation target. To customize models or effort levels, edit this file (and the corresponding agent/profile definitions it points to).

## Claude Code

| Tier | Target | Model / effort |
|---|---|---|
| T0 Lite | subagent `route-lite` | haiku / low |
| T1 Standard | subagent `route-std` | sonnet / medium |
| T2 Deep | subagent `route-deep` | opus / high |
| T3 Frontier | main loop handles it | session model / max effort |

Agent definitions: `~/.claude/agents/route-{lite,std,deep}.md`, or `<project>/.claude/agents/` for project-level installs (edit their frontmatter to change model/effort). Installed by `install/install.sh`.

## Codex

| Tier | Target | Model / effort |
|---|---|---|
| T0 Lite | `codex exec --profile lite` | gpt-5.4-mini / low |
| T1 Standard | `codex exec --profile std` | gpt-5.5 / medium |
| T2 Deep | `codex exec --profile deep` | gpt-5.5 / xhigh |
| T3 Frontier | main session continues | your default config |

Profile definitions: `~/.codex/lite.config.toml` / `std.config.toml` / `deep.config.toml` (one file per profile). Installed by `install/install.sh`.

Note: which model IDs are accepted depends on your Codex CLI version and account type (ChatGPT subscription vs API key). If a profile errors with "model not supported", swap in a model your setup accepts — the error message is immediate and costs nothing.

## Cross-model consultation (OpenRouter, optional for T2/T3)

| Use case | Model ID (recommended as of 2026-07) |
|---|---|
| Code review / implementation sanity check | `moonshotai/kimi-k2.7-code` (higher tier: `moonshotai/kimi-k3`) |
| Algorithm / coding consultation | `qwen/qwen3-coder-next` (long context: `qwen/qwen3-coder-plus`) |
| Cheap general consultation | `deepseek/deepseek-chat-v3.1` |

Model IDs rotate as vendors ship new versions. Check current IDs anytime with `node scripts/consult.mjs --models <keyword>` (no API key needed).

## Claude apps (claude.ai / desktop)

Model-specific subagents are not available there, so delegation is disabled. Use the rubric only to decide how deeply to think (whether extended thinking is warranted). See [platforms.md](platforms.md).

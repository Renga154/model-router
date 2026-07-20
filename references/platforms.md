# Platform adapters

Which harness you are running on is evident from your system prompt (Claude Code / Codex / claude.ai, etc.). Delegation mechanics per platform:

## Claude Code

- **Delegate** with the Agent tool, setting `subagent_type` to `route-lite` / `route-std` / `route-deep`.
- If those agent definitions are missing, fall back to the `general-purpose` agent with an explicit `model` parameter (haiku / sonnet / opus).
- Delegation prompts must include: background, absolute paths of target files, completion criteria, and "if this is harder than expected, reply `ESCALATE: <reason>` and stop".
- **Delegating to Codex** (optional): if a Codex MCP server is connected, use it for OpenAI-model execution or second opinions. Otherwise `codex exec --profile <tier> "<prompt>"` via Bash also works.

## Codex

- **In-session switching**: `/model` changes model and reasoning effort.
- **Delegate** from a subagent/shell with `codex exec --profile lite|std|deep "<prompt>"` (non-interactive, one-shot).
- Profiles live in `~/.codex/<name>.config.toml`; `--profile <name>` overrides model + effort together.
- Outside a git repository, add `--skip-git-repo-check`.

## Claude apps (claude.ai / desktop / mobile)

- This skill can be uploaded as-is: zip the skill folder → claude.ai **Settings → Capabilities → Skills**.
- Model-tiered subagents are unavailable there, so behavior degrades gracefully:
  - T0/T1: answer directly and concisely (don't spend extended thinking).
  - T2/T3: use extended thinking; compare design alternatives before answering when relevant.
- `scripts/consult.mjs` works if the code-execution environment is enabled and `OPENROUTER_API_KEY` is available in that environment.

## Future extensions (out of scope for v1)

- **Kimi Code CLI / Qwen Code**: both support the Agent Skills standard, so this skill folder can be distributed to them as-is (or via symlink). After installing, add adapter rows to routing.md.
  - Qwen Code: register OpenRouter under `modelProviders` in `~/.qwen/settings.json` to switch between Kimi/Qwen/DeepSeek with `/model`.
- **Proxy-layer routing**: [claude-code-router](https://github.com/musistudio/claude-code-router) can auto-route Claude Code's API requests themselves (background / think / longContext request classes) to different providers (requires API-key billing). A candidate for a hybrid setup combined with this skill's semantic classification.
- **LiteLLM Proxy**: a gateway candidate if multiple CLIs should share one model pool.

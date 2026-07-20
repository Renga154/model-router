# model-router

**Difficulty-based model & reasoning-effort auto-routing for AI coding agents.**

A portable [Agent Skill](https://agentskills.io) (SKILL.md) that makes your coding agent classify each task by difficulty (T0–T3) and delegate it to the cheapest model + reasoning effort that can do the job well — Haiku for typo fixes, Opus-tier for hard debugging, with optional second opinions from Kimi / Qwen / DeepSeek via OpenRouter.

Works on **Claude Code**, **Codex**, the **Claude apps** (claude.ai / desktop), and any platform that supports the open Agent Skills standard.

## How it works

| Tier | Task type | Claude Code | Codex |
|---|---|---|---|
| **T0 Lite** | Typos, renames, boilerplate, lookups | `route-lite` agent (haiku / low) | `--profile lite` |
| **T1 Standard** | Scoped bug fixes, small features, tests | `route-std` agent (sonnet / medium) | `--profile std` |
| **T2 Deep** | Cross-module changes, hard debugging, perf | `route-deep` agent (opus / high) | `--profile deep` |
| **T3 Frontier** | Architecture, ambiguous requirements | main loop, max effort | main session |

Guardrails: round up when unsure; escalate one tier and retry once on failure (delegates return `ESCALATE:` when out of their depth); security/auth/billing tasks are always ≥ T2; an explicit model choice from the user always wins.

The orchestrating agent does the classification semantically — no proxy server, no request heuristics, no infrastructure.

## Install

```bash
git clone https://github.com/Renga154/model-router.git ~/.agents/skills/model-router
bash ~/.agents/skills/model-router/install/install.sh
```

The installer is idempotent and never overwrites existing files. It:

1. links the skill into `~/.agents/skills/` (open standard path; Codex reads this) and `~/.claude/skills/` (Claude Code),
2. copies the three tier agents to `~/.claude/agents/`,
3. copies the three tier profiles to `~/.codex/` (skipped if Codex isn't installed).

Start a **new** Claude Code / Codex session and the routing is active. Invoke explicitly with `/model-router`, or just give your agent coding tasks — the skill's description triggers implicit matching.

**Claude apps (claude.ai / desktop):** zip this folder and upload it under **Settings → Capabilities → Skills**. Delegation degrades gracefully there (the rubric drives how deeply the model thinks instead).

## Always-on routing (recommended)

You don't need to type `/model-router` for every task:

- **Once per chat is enough** — skill instructions stay in context for the rest of that conversation, so a single explicit or implicit trigger keeps routing active for all subsequent requests in the chat.
- **Zero-invocation (always on)** — add one line to your agent's global instructions so every new session routes automatically:

  `~/.claude/CLAUDE.md` (Claude Code):

  ```markdown
  - Before starting any implementation/fix/debugging task, classify its difficulty (T0–T3) with the model-router skill and delegate to the matching tier agent (route-lite / route-std / route-deep). An explicit model choice from the user always wins.
  ```

  `~/.codex/AGENTS.md` (Codex):

  ```markdown
  - Before starting any implementation/fix/debugging task, classify its difficulty (T0–T3) using the model-router skill (~/.agents/skills/model-router/SKILL.md) and route accordingly: switch tiers via /model or delegate with `codex exec --profile lite|std|deep`. An explicit model choice from the user always wins.
  ```

Without these lines, the skill still triggers implicitly when the agent matches a task against the skill's description — the global instruction just makes it deterministic.

## Billing: what runs on what

**Your existing subscriptions do the heavy lifting; OpenRouter is optional and only for third-party consultations.**

| What | Runs on | Billed to |
|---|---|---|
| Claude Code tier agents (route-lite/std/deep) | Anthropic models via your Claude Code login | Your Claude subscription (or API key) — same as normal usage, just cheaper tiers |
| Codex tier profiles (lite/std/deep) | OpenAI models via your Codex login | Your ChatGPT subscription (or API key) — same as normal usage |
| Cross-model consultation (`scripts/consult.mjs`) | Kimi / Qwen / DeepSeek via OpenRouter | Your OpenRouter credits (BYOK, optional) |

Routing to cheaper tiers doesn't add a new cost channel — it makes your existing plan quota last longer by not spending top-tier tokens on trivial tasks. If you never set an OpenRouter key, nothing ever leaves your existing providers.

## BYOK — bring your own OpenRouter key (optional)

Cross-model consultation (asking Kimi / Qwen / DeepSeek for a second opinion on T2/T3 tasks) uses [OpenRouter](https://openrouter.ai). **This repo ships no keys and never will.** Each user supplies their own:

```bash
# 1. Create a key at https://openrouter.ai/settings/keys (prepaid credits, ~$5 goes a long way)
# 2. Add to your shell profile:
export OPENROUTER_API_KEY=sk-or-...
```

Without a key, everything else works normally — `scripts/consult.mjs` simply dry-runs (prints the request instead of sending it). The key is read from the environment at call time and is never logged or written to disk.

```bash
# Try it:
echo "What are the pitfalls of this retry design?" | node scripts/consult.mjs
node scripts/consult.mjs --models qwen        # search live model IDs (no key needed)
```

## Customize

Everything routes through one table: [`references/routing.md`](references/routing.md). To change models or effort levels, edit that table plus the file it points to (agent frontmatter for Claude Code, `~/.codex/<tier>.config.toml` for Codex). Platform mechanics live in [`references/platforms.md`](references/platforms.md).

Codex model IDs vary by CLI version and account type (ChatGPT subscription vs API). If a profile errors with "model not supported", swap the model in the profile file — the error is immediate and free.

## Repository layout

```
SKILL.md                  # the skill: rubric + routing procedure (portable core)
references/routing.md     # tier → model/effort table (single source of truth)
references/platforms.md   # per-platform delegation mechanics
scripts/consult.mjs       # OpenRouter consultation script (zero-dep, BYOK, dry-runs without a key)
install/install.sh        # idempotent installer
install/agents/           # Claude Code tier agents (route-lite / route-std / route-deep)
install/codex/            # Codex tier profiles (lite / std / deep)
```

## 日本語

タスクの難易度(T0〜T3)を AI エージェント自身が判定し、最適なモデル+推論レベルへ自動委譲する Agent Skills 標準のスキルです。typo 修正は Haiku、難解なデバッグは Opus 級、といったコスト最適化を追加インフラなしで実現します。

- **インストール**: 上記 `git clone` + `install.sh` の2行。新しいセッションから有効になります
- **常時適用**: `/model-router` は毎回不要です。1チャット内で一度発動すればそのチャット中は有効。さらに `~/.claude/CLAUDE.md` / `~/.codex/AGENTS.md` に1行追加すれば(上記 "Always-on routing" 参照)、全セッションで自動適用されます
- **課金**: Claude/Codex への振り分けは**各サブスクリプション(月額プラン)の枠を消費**します(通常利用と同じで、安いティアに振るほど枠が長持ちします)。OpenRouter の従量課金が使われるのは Kimi/Qwen 等へのセカンドオピニオン機能だけです
- **BYOK**: Kimi / Qwen へのセカンドオピニオン機能を使う場合のみ、各自で [OpenRouter](https://openrouter.ai/settings/keys) のキーを取得し `OPENROUTER_API_KEY` 環境変数に設定してください。このリポジトリにキーは一切含まれず、未設定でもその他の機能はすべて動作します(consult.mjs は dry-run になります)
- **カスタマイズ**: [`references/routing.md`](references/routing.md) の表を編集するだけです

## License

[MIT](LICENSE)

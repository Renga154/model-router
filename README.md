# model-router

**日本語版はこちら → [README.ja.md](README.ja.md)**

**Automatically use cheap models for easy tasks and powerful models for hard ones.**

model-router is a "skill" (an instruction file) for AI coding assistants like **Claude Code** and **Codex**. Once installed, your assistant looks at each task you give it, judges how difficult it is, and hands it to the most cost-effective model that can do the job well:

- Fixing a typo? → a small, fast, cheap model (e.g. Haiku)
- Adding a small feature? → a mid-tier model (e.g. Sonnet)
- Debugging something gnarly across many files? → a top-tier model with deep reasoning (e.g. Opus)

You keep working exactly as before — just give your assistant tasks in plain language. The routing happens automatically, and your subscription quota lasts longer because top-tier tokens are no longer spent on trivial work.

## What you need

- **Claude Code** and/or **Codex CLI** installed and logged in (either one is fine; both work together)
- **git** (to download this repository)
- **Node.js 18+** — only needed for the optional "second opinion" feature described below

No servers, no databases, no background processes. This is just instruction files plus a few small config files.

## Install (2 commands)

Open your terminal and run:

```bash
git clone https://github.com/Renga154/model-router.git ~/.agents/skills/model-router
bash ~/.agents/skills/model-router/install/install.sh
```

What these do:

1. **`git clone ...`** downloads this repository into `~/.agents/skills/model-router` — the standard folder where skill-compatible AI tools look for skills.
2. **`install.sh`** wires everything up:
   - links the skill so both Claude Code and Codex can find it,
   - adds three "tier agents" for Claude Code (small/medium/large executors),
   - adds three "tier profiles" for Codex (skipped automatically if you don't use Codex).

The installer is safe to run multiple times and **never overwrites files you already have** — if something exists, it skips it and tells you.

Then open a **new** Claude Code or Codex session (existing sessions won't see it), and you're done.

**Using the Claude apps (claude.ai / desktop) instead of the CLI?** Compress this folder into a zip and upload it at **Settings → Capabilities → Skills**. The app can't switch models per task, but the skill still helps it decide when to think deeply and when to answer quickly.

## How it works

The skill teaches your assistant a 4-level difficulty scale and where to send each level:

| Tier | Typical tasks | Claude Code uses | Codex uses |
|---|---|---|---|
| **T0 Lite** | Typo fixes, renames, boilerplate, "what's in this file?" | Haiku, low effort | small model, low effort |
| **T1 Standard** | Clear bug fixes, small features, adding tests | Sonnet, medium effort | mid model, medium effort |
| **T2 Deep** | Multi-file changes, hard debugging, performance | Opus, high effort | large model, max effort |
| **T3 Frontier** | Architecture decisions, vague/ambiguous requirements | the main session itself, thinking at full depth | your default setup |

Built-in safety rails:

- **When unsure, it rounds up** to the stronger tier — quality is never sacrificed to save money.
- **If a cheap model gets stuck**, it reports back honestly (`ESCALATE`) and the task is retried one tier up, once. If that fails too, the main assistant takes over itself.
- **Anything touching security, logins, or payments** always goes to T2 or above.
- **If you name a model yourself** ("do this with Opus"), your choice always wins.

At the end of each task, the assistant tells you in one line which tier/model did the work.

## Make it always-on (recommended)

You do **not** need to type `/model-router` before every request:

- **Once per chat is enough.** After the skill activates once in a conversation (explicitly, or because the assistant recognized a matching task), it stays active for every following request in that same chat.
- **Better: make it automatic in every chat.** Add one line to your assistant's global instruction file, and every new session routes from the very first message:

  For Claude Code, add to `~/.claude/CLAUDE.md` (create the file if it doesn't exist):

  ```markdown
  - Before starting any implementation/fix/debugging task, classify its difficulty (T0–T3) with the model-router skill and delegate to the matching tier agent (route-lite / route-std / route-deep). An explicit model choice from the user always wins.
  ```

  For Codex, add to `~/.codex/AGENTS.md`:

  ```markdown
  - Before starting any implementation/fix/debugging task, classify its difficulty (T0–T3) using the model-router skill (~/.agents/skills/model-router/SKILL.md) and route accordingly: switch tiers via /model or delegate with `codex exec --profile lite|std|deep`. An explicit model choice from the user always wins.
  ```

## Who gets billed for what?

**Short answer: your existing subscriptions do almost everything. No new costs unless you opt in to one optional feature.**

| Feature | Which service runs it | Who pays |
|---|---|---|
| Claude Code routing (Haiku/Sonnet/Opus tiers) | Anthropic, through your normal Claude Code login | Your existing Claude subscription (or API key) — same as your everyday usage |
| Codex routing (lite/std/deep profiles) | OpenAI, through your normal Codex login | Your existing ChatGPT subscription (or API key) — same as your everyday usage |
| Optional: second opinions from Kimi / Qwen / DeepSeek | OpenRouter (a pay-as-you-go model marketplace) | Your own OpenRouter credits — **only if you choose to set this up** |

Routing doesn't open a new billing channel for Claude/OpenAI work — it actually stretches your plan further, because easy tasks stop consuming expensive top-tier tokens. If you never touch the OpenRouter feature, nothing ever leaves the providers you already use.

## Optional: second opinions from other AI models (BYOK)

For hard design questions, it can help to ask a completely different AI family ("would Kimi or Qwen approach this differently?"). The included script `scripts/consult.mjs` does this through [OpenRouter](https://openrouter.ai), a service that gives access to many AI models with a single API key.

**BYOK = Bring Your Own Key.** This repository contains no API keys and never will. If you want this feature, you create your own key:

1. Sign up at [openrouter.ai](https://openrouter.ai) and create a key at **[openrouter.ai/settings/keys](https://openrouter.ai/settings/keys)** (keys look like `sk-or-...`).
2. Buy a small amount of prepaid credits (about $5 goes a long way — a typical consultation costs well under $0.01).
3. Tell your computer about the key by adding one line to your shell profile (`~/.zshrc` on macOS):

   ```bash
   export OPENROUTER_API_KEY=sk-or-your-key-here
   ```

   Then restart your terminal (or run `source ~/.zshrc`).

**If you skip all of this, everything else still works.** Without a key the script runs in "dry-run" mode: it shows you what it *would* send, sends nothing, and exits cleanly. The key is read from your environment at the moment of use — it is never written to disk or logged.

Try it:

```bash
echo "What are the pitfalls of this retry design?" | node ~/.agents/skills/model-router/scripts/consult.mjs
node ~/.agents/skills/model-router/scripts/consult.mjs --models qwen   # list available model IDs (works without a key)
```

## Customize

All routing decisions flow through one table: [`references/routing.md`](references/routing.md). Want different models or effort levels? Edit that table, plus the file it points to:

- Claude Code tiers: the `model:` / `effort:` lines in `~/.claude/agents/route-*.md`
- Codex tiers: `~/.codex/lite.config.toml`, `std.config.toml`, `deep.config.toml`

Note for Codex users: which model names are accepted depends on your CLI version and account type (ChatGPT subscription vs API key). If a profile fails with "model not supported", just edit the profile file to a model you have — the error appears immediately and costs nothing.

## Uninstall

```bash
rm ~/.claude/skills/model-router ~/.agents/skills/model-router   # remove links (or the clone itself)
rm ~/.claude/agents/route-lite.md ~/.claude/agents/route-std.md ~/.claude/agents/route-deep.md
rm ~/.codex/lite.config.toml ~/.codex/std.config.toml ~/.codex/deep.config.toml
```

Also delete any lines you added to `~/.claude/CLAUDE.md` / `~/.codex/AGENTS.md`.

## FAQ

**Q. Does this cost extra money?**
No. Claude/Codex routing uses your existing subscriptions, at cheaper tiers than you'd otherwise burn. The only optional paid element is OpenRouter, which you set up yourself only if you want cross-model second opinions.

**Q. Is my API key safe?**
The repository ships no keys, and the consultation script only reads your key from an environment variable at call time — it never stores or logs it. `.gitignore` also blocks `.env` and `*.key` files from ever being committed.

**Q. Will cheap models produce worse results?**
The rubric only sends genuinely trivial work to small models, rounds up whenever unsure, and automatically escalates if a small model struggles. Hard tasks always get strong models.

**Q. My assistant didn't route a task — why?**
Skills activate when the assistant matches your request against the skill description; that matching is not 100% deterministic. Add the one-line global instruction from "Make it always-on" above to make it fire every time, or type `/model-router` once at the start of a chat.

## Repository layout

```
SKILL.md                  # the skill itself: difficulty rubric + routing procedure
references/routing.md     # tier → model/effort table (single source of truth)
references/platforms.md   # per-platform delegation mechanics
scripts/consult.mjs       # optional OpenRouter consultation script (zero-dep, BYOK, dry-runs without a key)
install/install.sh        # idempotent installer
install/agents/           # Claude Code tier agents (route-lite / route-std / route-deep)
install/codex/            # Codex tier profiles (lite / std / deep)
```

## License

[MIT](LICENSE)

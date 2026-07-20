#!/usr/bin/env bash
# model-router installer — links the skill into agent discovery paths and installs
# tier agents (Claude Code) and tier profiles (Codex). Idempotent; never overwrites
# existing files. No secrets are written anywhere (BYOK: you set OPENROUTER_API_KEY yourself).
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLAUDE_AGENTS="$HOME/.claude/agents"
CODEX_DIR="$HOME/.codex"

echo "Installing model-router from: $REPO_DIR"

link_skill() {
  local target="$1"
  local current
  current="$(readlink -f "$target" 2>/dev/null || true)"
  if [ "$current" = "$REPO_DIR" ]; then
    echo "  ok:      $target (already linked)"
  elif [ -e "$target" ]; then
    echo "  skip:    $target exists and is not this repo — resolve manually if intended"
  else
    mkdir -p "$(dirname "$target")"
    ln -s "$REPO_DIR" "$target"
    echo "  linked:  $target -> $REPO_DIR"
  fi
}

echo "1) Skill discovery paths"
link_skill "$HOME/.agents/skills/model-router"   # open Agent Skills standard (Codex and others)
link_skill "$HOME/.claude/skills/model-router"   # Claude Code

echo "2) Claude Code tier agents -> $CLAUDE_AGENTS"
mkdir -p "$CLAUDE_AGENTS"
for f in "$REPO_DIR"/install/agents/*.md; do
  base="$(basename "$f")"
  if [ -e "$CLAUDE_AGENTS/$base" ]; then
    echo "  skip:    $base already exists"
  else
    cp "$f" "$CLAUDE_AGENTS/$base"
    echo "  copied:  $base"
  fi
done

echo "3) Codex tier profiles -> $CODEX_DIR"
if [ -d "$CODEX_DIR" ]; then
  for f in "$REPO_DIR"/install/codex/*.config.toml; do
    base="$(basename "$f")"
    if [ -e "$CODEX_DIR/$base" ]; then
      echo "  skip:    $base already exists"
    else
      cp "$f" "$CODEX_DIR/$base"
      echo "  copied:  $base"
    fi
  done
else
  echo "  note:    ~/.codex not found — skipping (install Codex CLI first if you want tier profiles)"
fi

cat <<'EOT'

Done. New Claude Code / Codex sessions will pick up the skill.

Optional (BYOK) — enable cross-model consultation (Kimi / Qwen / DeepSeek via OpenRouter):
  1. Create a key at https://openrouter.ai/settings/keys
  2. Add to your shell profile:  export OPENROUTER_API_KEY=sk-or-...
Without a key, everything else still works; scripts/consult.mjs runs in dry-run mode.

Note: Codex profile model IDs depend on your CLI version and account type. If a profile
errors with "model not supported", edit ~/.codex/<name>.config.toml to a model you have.
EOT

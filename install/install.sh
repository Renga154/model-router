#!/usr/bin/env bash
# model-router installer.
#
#   install.sh                     user-level install (default): links the skill into
#                                  ~/.agents/skills and ~/.claude/skills, copies tier agents
#                                  to ~/.claude/agents and tier profiles to ~/.codex
#   install.sh --project [DIR]     project-level install: copies the skill into
#                                  DIR/.agents/skills and DIR/.claude/skills and the tier
#                                  agents into DIR/.claude/agents (DIR defaults to the
#                                  current directory). Codex tier profiles are per-user,
#                                  so they are still offered at ~/.codex.
#
# Idempotent; never overwrites existing files. No secrets are written anywhere
# (BYOK: you set OPENROUTER_API_KEY yourself).
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CODEX_DIR="$HOME/.codex"

MODE="user"
PROJECT_DIR=""
if [ "${1:-}" = "--project" ]; then
  MODE="project"
  PROJECT_DIR="$(cd "${2:-$PWD}" && pwd)"
elif [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
  sed -n '2,14p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
  exit 0
elif [ -n "${1:-}" ]; then
  echo "unknown option: $1 (try --help)" >&2
  exit 1
fi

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

# Copies the portable part of the skill (SKILL.md, references/, scripts/) to a directory.
copy_skill() {
  local target="$1"
  if [ -e "$target" ]; then
    echo "  skip:    $target already exists (delete it and re-run to update)"
    return
  fi
  mkdir -p "$target"
  cp "$REPO_DIR/SKILL.md" "$target/"
  cp -R "$REPO_DIR/references" "$REPO_DIR/scripts" "$target/"
  echo "  copied:  $target"
}

install_agents() {
  local agents_dir="$1"
  mkdir -p "$agents_dir"
  for f in "$REPO_DIR"/install/agents/*.md; do
    local base
    base="$(basename "$f")"
    if [ -e "$agents_dir/$base" ]; then
      echo "  skip:    $base already exists"
    else
      cp "$f" "$agents_dir/$base"
      echo "  copied:  $base"
    fi
  done
}

install_codex_profiles() {
  if [ -d "$CODEX_DIR" ]; then
    for f in "$REPO_DIR"/install/codex/*.config.toml; do
      local base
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
}

if [ "$MODE" = "user" ]; then
  echo "Installing model-router (user-level) from: $REPO_DIR"
  echo "1) Skill discovery paths"
  link_skill "$HOME/.agents/skills/model-router"   # open Agent Skills standard (Codex and others)
  link_skill "$HOME/.claude/skills/model-router"   # Claude Code
  echo "2) Claude Code tier agents -> ~/.claude/agents"
  install_agents "$HOME/.claude/agents"
  echo "3) Codex tier profiles -> ~/.codex"
  install_codex_profiles
else
  echo "Installing model-router (project-level) into: $PROJECT_DIR"
  echo "1) Skill copies (real files, safe to commit — no symlinks)"
  copy_skill "$PROJECT_DIR/.agents/skills/model-router"   # Codex reads this path in a repo
  copy_skill "$PROJECT_DIR/.claude/skills/model-router"   # Claude Code project skills
  echo "2) Claude Code tier agents -> $PROJECT_DIR/.claude/agents"
  install_agents "$PROJECT_DIR/.claude/agents"
  echo "3) Codex tier profiles (per-user, not per-project) -> ~/.codex"
  install_codex_profiles
  echo
  echo "Commit the new .agents/ and .claude/ files if you want teammates to get the skill too."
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

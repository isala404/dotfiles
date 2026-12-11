#!/usr/bin/env bash
set -euo pipefail

# Resolve the real checkout path (pwd -P follows symlinks) so this works whether
# invoked directly or via the ~/.dotfiles symlink, and never points it at itself.
DOTFILES_DIR="$(cd "$(dirname "$0")/.." && pwd -P)"

# Stable, location-agnostic handle to this checkout. Nix configs and the
# weekly-sync daemon reference ~/.dotfiles so the real path stays off the
# public repo. This script discovers its own location, so nothing is hardcoded.
ln -sfn "$DOTFILES_DIR" "$HOME/.dotfiles"

# Install Mainframe binary if missing (local repo build or latest CI artifact via gh).
mkdir -p "$HOME/.local/bin"
if [ ! -x "$HOME/.local/bin/mainframe" ]; then
  if [ -d "$HOME/Projects/memory-mcp" ] && command -v go >/dev/null 2>&1; then
    (cd "$HOME/Projects/memory-mcp" && go build -o "$HOME/.local/bin/mainframe" ./cmd/mainframe)
  elif command -v gh >/dev/null 2>&1; then
    tmp_mem="$(mktemp -d)"
    trap 'rm -rf "$tmp_mem"' EXIT
    run_id="$(gh run list -R isala404/memory-mcp -w ci.yml -s success -L 1 --json databaseId -q '.[0].databaseId' 2>/dev/null || true)"
    if [ -n "$run_id" ] && gh run download "$run_id" -R isala404/memory-mcp -n mainframe-darwin-arm64 -D "$tmp_mem" 2>/dev/null; then
      tar -xzf "$tmp_mem"/mainframe-darwin-arm64.tar.gz -C "$HOME/.local/bin" mainframe
      chmod 755 "$HOME/.local/bin/mainframe"
    fi
  fi
fi

# Install Mainframe local wrapper (streams machine token from BWS agents vault; zero plaintext on disk).
cat >"$HOME/.local/bin/mainframe-local" <<'EOF'
#!/bin/bash
set -euo pipefail

SECRETCTL="${SECRETCTL:-$HOME/.nix-profile/bin/secretctl}"
if [[ ! -x "$SECRETCTL" ]]; then
  SECRETCTL="$(command -v secretctl)"
fi

exec "$HOME/.local/bin/mainframe" mcp \
  -url https://mainframe.isala.me/mcp \
  -token-file <("$SECRETCTL" reveal secret://bws/agents/0ece1afd-9c5a-4955-91db-b50c009106d1)
EOF
chmod 755 "$HOME/.local/bin/mainframe-local"

# Register Mainframe MCP globally across installed AI agents (idempotent).
if command -v claude >/dev/null 2>&1; then
  claude mcp list 2>/dev/null | grep -q '^mainframe:' || \
    claude mcp add --scope user --transport stdio mainframe -- "$HOME/.local/bin/mainframe-local" || true
fi
if command -v codex >/dev/null 2>&1; then
  codex mcp list 2>/dev/null | grep -q '^mainframe ' || \
    codex mcp add mainframe -- "$HOME/.local/bin/mainframe-local" || true
fi
mkdir -p "$HOME/.gemini/config"
if [ ! -s "$HOME/.gemini/config/mcp_config.json" ]; then
  cat >"$HOME/.gemini/config/mcp_config.json" <<EOF
{
  "mcpServers": {
    "mainframe": {
      "command": "$HOME/.local/bin/mainframe-local",
      "args": []
    }
  }
}
EOF
fi
mkdir -p "$HOME/.config/opencode"
if [ ! -f "$HOME/.config/opencode/opencode.jsonc" ]; then
  cat >"$HOME/.config/opencode/opencode.jsonc" <<EOF
{
  "\$schema": "https://opencode.ai/config.json",
  "mcp": {
    "mainframe": {
      "type": "local",
      "command": ["$HOME/.local/bin/mainframe-local"],
      "enabled": true
    }
  }
}
EOF
fi

# Sync minimal memory_init bootstrap stub to all agent config locations.
# Full instructions, memories, skills, and project journals live on Memory MCP.
agents_src="$DOTFILES_DIR/workflows/base/AGENTS.md"
targets=(
  "$HOME/.claude/CLAUDE.md"
  "$HOME/.agents/AGENTS.md"
  "$HOME/.codex/AGENTS.md"
  "$HOME/.gemini/GEMINI.md"
)

for target in "${targets[@]}"; do
  mkdir -p "$(dirname "$target")"
  cp "$agents_src" "$target"
done

# Codex user rules
mkdir -p "$HOME/.codex/rules"
cp "$DOTFILES_DIR/workflows/base/isala.rules" "$HOME/.codex/rules/isala.rules"

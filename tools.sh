#!/usr/bin/env bash
# Outils hors Claude Code, installés sur ta machine. Relançable. Prérequis : brew install uv node
set -euo pipefail
command -v uv >/dev/null || { echo "uv absent : brew install uv" >&2; exit 1; }

uv tool install "markitdown[all]"     # forme uv non documentée par le README de markitdown (seul pip l'est) : si elle échoue, signale-le
uv tool install specify-cli --from git+https://github.com/github/spec-kit.git
uv tool install claude-monitor
uv tool install code-review-graph     # puis, par projet : code-review-graph install
uv tool install -p 3.13 serena-agent  # MCP par projet : serena start-mcp-server --context claude-code --project-from-cwd
uv tool install harlequin             # IDE SQL DuckDB (DuckDB inclus ; l'extra [duckdb] de la spec n'est pas documenté)

if command -v brew >/dev/null; then
  brew install tmux gh lazygit yazi gitleaks claude-squad zellij
  ln -sf "$(brew --prefix)/bin/claude-squad" "$(brew --prefix)/bin/cs"
else
  echo "Homebrew absent : installer à la main tmux, gh, lazygit, yazi, gitleaks, claude-squad (zellij optionnel)"
fi

# gemini-cli : plus d'offre gratuite individuelle d'après son README (Code Assist payant ou clé API) ; envoie tes prompts à Google
if command -v npm >/dev/null; then npm install -g @google/gemini-cli; fi

if command -v npm >/dev/null; then npm install -g ccusage; else echo "npm absent : brew install node (ccusage ignoré)"; fi

# Agent-Monitor (hors dépôt Git). Node 22.22 ou plus d'après son README.
AM="$HOME/tools/Claude-Code-Agent-Monitor"
if [ -d "$AM" ]; then
  echo "Agent-Monitor déjà présent : $AM"
elif command -v node >/dev/null && [ "$(node -p 'process.versions.node.split(".")[0]')" -ge 22 ]; then
  mkdir -p "$HOME/tools" && git clone https://github.com/hoangsonww/Claude-Code-Agent-Monitor.git "$AM" && (cd "$AM" && npm run setup)
else
  echo "Agent-Monitor ignoré : Node 22.22 ou plus requis"
fi
echo "Reste à la main : claude-devtools (brew install --cask claude-devtools), agentmemory (optionnel)"

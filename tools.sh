#!/usr/bin/env bash
# Outils hors Claude Code, installés sur ta machine. Relançable. Prérequis : brew install uv node
set -euo pipefail
command -v uv >/dev/null || { echo "uv absent : brew install uv" >&2; exit 1; }

uv tool install "markitdown[all]"     # forme uv non documentée par le README de markitdown (seul pip l'est) : si elle échoue, signale-le
uv tool install specify-cli --from git+https://github.com/github/spec-kit.git
uv tool install claude-monitor
uv tool install code-review-graph     # puis, par projet : code-review-graph install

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

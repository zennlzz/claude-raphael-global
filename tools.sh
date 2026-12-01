#!/usr/bin/env bash
# Outils hors Claude Code, installés sur ta machine. Relançable. Prérequis : brew install uv
set -euo pipefail

# markitdown (microsoft/markitdown) : Office/PDF vers Markdown. Python 3.10 à 3.14.
# Ne lui donne pas d'entrées non fiables : il lit fichiers et URL avec tes droits.
python3 -m venv "$HOME/.venvs/markitdown"
"$HOME/.venvs/markitdown/bin/pip" install --quiet 'markitdown[all]'
mkdir -p "$HOME/.local/bin"
ln -sf "$HOME/.venvs/markitdown/bin/markitdown" "$HOME/.local/bin/markitdown"
echo "OK : markitdown -> ~/.local/bin/markitdown (~/.local/bin doit être dans le PATH)"

if command -v uv >/dev/null; then
  uv tool install specify-cli           # github/spec-kit : par projet, 'specify init --here --force --integration claude'
  uv tool install code-review-graph     # par projet qui grossit : 'code-review-graph install --platform claude-code' puis 'code-review-graph build'
else
  echo "uv absent : brew install uv, puis relance tools.sh (spec-kit et code-review-graph ignorés)"
fi

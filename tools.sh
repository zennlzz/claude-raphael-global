#!/usr/bin/env bash
# Outils hors Claude Code, installés sur ta machine. Relançable.
set -euo pipefail

# markitdown (microsoft/markitdown) : convertit Office/PDF en Markdown. Python 3.10 à 3.14.
# Ne lui donne pas d'entrées non fiables : il lit fichiers et URL avec tes droits.
python3 -m venv "$HOME/.venvs/markitdown"
"$HOME/.venvs/markitdown/bin/pip" install --quiet 'markitdown[all]'
mkdir -p "$HOME/.local/bin"
ln -sf "$HOME/.venvs/markitdown/bin/markitdown" "$HOME/.local/bin/markitdown"
echo "OK : markitdown -> ~/.local/bin/markitdown (vérifie que ~/.local/bin est dans le PATH)"

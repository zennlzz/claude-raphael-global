#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "${1:-.}" && pwd)"
MONITOR_DIR="$HOME/tools/Claude-Code-Agent-Monitor"

# tool_or_shell <outil> <installation> : lance l'outil, sinon indique comment l'installer et laisse un shell
tool_or_shell() {
  printf 'if command -v %s >/dev/null 2>&1; then exec %s; else echo "%s absent : %s"; exec "${SHELL:-bash}"; fi' "$1" "$1" "$1" "$2"
}

if command -v tmux >/dev/null 2>&1; then
  SESSION="claude-cockpit"
  tmux kill-session -t "$SESSION" 2>/dev/null || true
  tmux new-session -d -s "$SESSION" -c "$PROJECT_DIR" "claude"
  tmux split-window -h -l 42% -t "$SESSION:0.0" -c "$PROJECT_DIR" "claude-monitor"
  if [ -d "$MONITOR_DIR" ]; then
    tmux split-window -v -l 50% -t "$SESSION:0.1" -c "$MONITOR_DIR" "npm run dev"
  else
    tmux split-window -v -l 50% -t "$SESSION:0.1" -c "$PROJECT_DIR" "npx ccusage@latest blocks --live"
  fi
  tmux select-pane -t "$SESSION:0.0"
  # 2e fenêtre « Git & SQL » : lazygit à gauche, harlequin à droite (yazi : lancer `yazi` dans un shell)
  tmux new-window -t "$SESSION" -n "Git & SQL" -c "$PROJECT_DIR" "$(tool_or_shell lazygit 'brew install lazygit')"
  tmux split-window -h -l 50% -t "$SESSION:1" -c "$PROJECT_DIR" "$(tool_or_shell harlequin 'uv tool install harlequin')"
  tmux select-window -t "$SESSION:0"
  exec tmux attach-session -t "$SESSION"
else
  cd "$PROJECT_DIR"
  exec claude
fi

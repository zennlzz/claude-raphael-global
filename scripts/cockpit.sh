#!/usr/bin/env bash
# Cockpit tmux. Usage : cockpit.sh [--sql] [--reset] [dossier-projet]
# Onglet 1 : claude | claude-monitor / Agent-Monitor.  Onglet 2 « Dev Tools » : lazygit | yazi (ou harlequin avec --sql).
set -euo pipefail

SQL=0
RESET=0
DIR_ARG="."
for arg in "$@"; do
  case "$arg" in
    --sql) SQL=1 ;;
    --reset) RESET=1 ;;
    *) DIR_ARG="$arg" ;;
  esac
done

PROJECT_DIR="$(cd "$DIR_ARG" && pwd)"
MONITOR_DIR="$HOME/tools/Claude-Code-Agent-Monitor"
SESSION="claude-cockpit"

# tool_or_shell <outil> <installation> : lance l'outil, sinon indique comment l'installer et laisse un shell
tool_or_shell() {
  printf 'if command -v %s >/dev/null 2>&1; then exec %s; else echo "%s absent : %s"; exec "${SHELL:-bash}"; fi' "$1" "$1" "$1" "$2"
}

if ! command -v tmux >/dev/null 2>&1; then
  echo "tmux absent : lancement simple de Claude Code (brew install tmux pour le cockpit)." >&2
  cd "$PROJECT_DIR"
  exec claude
fi

if tmux has-session -t "$SESSION" 2>/dev/null; then
  if [ "$RESET" -eq 1 ]; then
    tmux kill-session -t "$SESSION"
  else
    exec tmux attach-session -t "$SESSION"
  fi
fi

tmux new-session -d -s "$SESSION" -n "Claude Cockpit" -c "$PROJECT_DIR" "claude"
tmux split-window -h -l 42% -t "$SESSION:0.0" -c "$PROJECT_DIR" "$(tool_or_shell claude-monitor 'uv tool install claude-monitor')"
if [ -d "$MONITOR_DIR" ]; then
  tmux split-window -v -l 50% -t "$SESSION:0.1" -c "$MONITOR_DIR" "npm run dev"
else
  tmux split-window -v -l 50% -t "$SESSION:0.1" -c "$PROJECT_DIR" "npx ccusage@latest blocks --live"
fi

tmux new-window -t "$SESSION" -n "Dev Tools" -c "$PROJECT_DIR" "$(tool_or_shell lazygit 'brew install lazygit')"
if [ "$SQL" -eq 1 ]; then
  tmux split-window -h -l 50% -t "$SESSION:1" -c "$PROJECT_DIR" "$(tool_or_shell harlequin 'uv tool install harlequin')"
else
  tmux split-window -h -l 50% -t "$SESSION:1" -c "$PROJECT_DIR" "$(tool_or_shell yazi 'brew install yazi')"
fi

tmux select-window -t "$SESSION:0"
tmux select-pane -t "$SESSION:0.0"
exec tmux attach-session -t "$SESSION"

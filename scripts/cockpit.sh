#!/usr/bin/env bash
# Cockpit tmux. Usage : cockpit.sh [--sql] [--reset] [dossier-projet]
# Onglet 1 : claude | claude-monitor / Agent-Monitor.  Onglet 2 « Dev Tools » : lazygit | yazi (ou harlequin avec --sql).
# Interne : cockpit.sh --pane <outil|monitor> lance le contenu d'un volet.
set -euo pipefail

SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"

has() { command -v "$1" >/dev/null 2>&1; }

hint() {
  case "$1" in
    claude) echo "installer Claude Code" ;;
    claude-monitor | harlequin) echo "uv tool install $1" ;;
    *) echo "brew install $1" ;;
  esac
}

# ccusage n'a plus de mode « --live » : on rafraîchit le bloc actif toutes les 30 s.
usage_loop() {
  local -a cmd
  if has ccusage; then
    cmd=(ccusage)
  elif has npx; then
    cmd=(npx -y ccusage@20.1.2)
  else
    echo "ccusage et npx absents : installer Node.js."
    return 0
  fi
  while "${cmd[@]}" blocks --active; do
    sleep 30 || return 0 # Ctrl+C pendant l'attente
    clear
  done
  echo "ccusage a échoué (voir ci-dessus)."
}

# Agent-Monitor : serveur local (:4820, interface :5173), sinon repli sur ccusage.
monitor_pane() {
  local dir="${AGENT_MONITOR_DIR:-$HOME/tools/Claude-Code-Agent-Monitor}"
  [ -d "$dir" ] || dir="$HOME/Claude-Code-Agent-Monitor"
  if (exec 3<>/dev/tcp/127.0.0.1/4820) 2>/dev/null; then
    echo "Agent-Monitor déjà lancé : http://localhost:5173 (API :4820)"
  elif [ -d "$dir" ] && has npm; then
    echo "Interface : http://localhost:5173 (API :4820)"
    # Les hooks s'installent par bootstrap-host --install --with-monitor, jamais en douce au lancement.
    (cd "$dir" && CCAM_NO_AUTO_HOOKS=1 npm run dev) || true
    echo "Agent-Monitor arrêté : repli sur ccusage."
  else
    echo "Agent-Monitor absent : repli sur ccusage."
  fi
  usage_loop
}

# Un volet reste toujours ouvert sur un shell : rien ne disparaît en silence.
run_pane() {
  trap : INT # Ctrl+C arrête l'outil, pas le volet
  if [ "$1" = "monitor" ]; then
    monitor_pane
  elif has "$1"; then
    "$1" || echo "$1 s'est arrêté avec une erreur."
  else
    echo "$1 absent : $(hint "$1")"
  fi
  exec "${SHELL:-bash}"
}

if [ "${1:-}" = "--pane" ]; then run_pane "$2"; fi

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
# Une session par projet : nom du dossier assaini + hash court du chemin complet.
SESSION="claude-$(basename "$PROJECT_DIR" | LC_ALL=C tr -c 'A-Za-z0-9_\n-' '-')-$(printf '%s' "$PROJECT_DIR" | cksum | awk '{printf "%04x", $1 % 65536}')"

if ! has tmux; then
  echo "tmux absent : lancement simple de Claude Code (brew install tmux pour le cockpit)." >&2
  has claude || {
    echo "claude absent : installer Claude Code." >&2
    exit 1
  }
  cd "$PROJECT_DIR"
  exec claude
fi

if tmux has-session -t "=$SESSION" 2>/dev/null; then
  if [ "$RESET" -eq 1 ]; then
    tmux kill-session -t "$SESSION"
  else
    exec tmux attach-session -t "$SESSION"
  fi
fi

pane() { printf 'bash %q --pane %s' "$SELF" "$1"; }
RIGHT="yazi"
if [ "$SQL" -eq 1 ]; then RIGHT="harlequin"; fi

# Identifiants de volet plutôt que des index : valable quel que soit base-index.
main="$(tmux new-session -d -P -F '#{pane_id}' -s "$SESSION" -n "Claude Cockpit" -c "$PROJECT_DIR" "$(pane claude)")"
side="$(tmux split-window -h -l 42% -P -F '#{pane_id}' -t "$main" -c "$PROJECT_DIR" "$(pane claude-monitor)")"
tmux split-window -v -l 50% -t "$side" -c "$PROJECT_DIR" "$(pane monitor)"
tools="$(tmux new-window -P -F '#{pane_id}' -t "$SESSION" -n "Dev Tools" -c "$PROJECT_DIR" "$(pane lazygit)")"
tmux split-window -h -l 50% -t "$tools" -c "$PROJECT_DIR" "$(pane "$RIGHT")"

tmux select-window -t "$main"
tmux select-pane -t "$main"
exec tmux attach-session -t "$SESSION"

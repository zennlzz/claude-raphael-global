#!/usr/bin/env bash
# Crée un projet : init-project.sh <nom> [python-app|web-fullstack|data-ml|blank] [--excel]
set -euo pipefail

usage() {
  echo "Usage: $0 <nom-projet> [python-app|web-fullstack|data-ml|blank] [--excel]" >&2
  exit 1
}

[ $# -ge 1 ] || usage
NOM="$1"
ARCHETYPE="${2:-python-app}"
EXCEL="${3:-}"
[ -z "$EXCEL" ] || [ "$EXCEL" = "--excel" ] || usage

case "$NOM" in
  "" | *[!a-z0-9._-]* | [!a-z0-9]*)
    echo "Nom invalide : minuscules, chiffres, '.', '_' et '-', en commençant par une lettre ou un chiffre." >&2
    exit 1
    ;;
esac

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(dirname "$SCRIPT_DIR")"

case "$ARCHETYPE" in
  python-app) PRESET="project-base" ;;
  web-fullstack) PRESET="project-web" ;;
  data-ml) PRESET="project-data" ;;
  blank) PRESET="project-base" ;;
  *) usage ;;
esac

if [ -e "$NOM" ]; then
  echo "Le dossier $NOM existe déjà : abandon pour ne rien écraser." >&2
  exit 1
fi

mkdir -p "$NOM"
cd "$NOM"
PROJECT_DIR="$PWD"

cp -R "$REPO/templates/common/." .
cp -R "$REPO/templates/$ARCHETYPE/." .
cp "$REPO/mcp/$PRESET.mcp.json" .mcp.json
# Preset optionnel : le serveur Excel n'est ajouté que sur demande.
if [ "$EXCEL" = "--excel" ]; then
  python3 -c 'import json,sys
base, extra = (json.load(open(p, encoding="utf-8")) for p in sys.argv[1:3])
base["mcpServers"].update(extra["mcpServers"])
open(sys.argv[1], "w", encoding="utf-8").write(json.dumps(base, indent=2) + "\n")' .mcp.json "$REPO/mcp/project-excel.mcp.json"
fi

# Remplacement des jetons (sans sed : un nom ne peut pas injecter de motif)
while IFS= read -r -d '' f; do
  content="$(cat "$f")"
  content="${content//__PROJECT_NAME__/$NOM}"
  content="${content//__PROJECT_DIR__/$PROJECT_DIR}"
  printf '%s\n' "$content" > "$f"
done < <(grep -rl --null -e '__PROJECT_NAME__' -e '__PROJECT_DIR__' . || true)

git init -q

# Projets sans Python : le hook gitleaks exige pre-commit, installé ici s'il manque.
install_secret_hook() {
  local pc
  pc="$(command -v pre-commit || true)"
  if [ -z "$pc" ] && command -v uv >/dev/null 2>&1 && uv tool install pre-commit==4.7.0; then
    pc="$(uv tool dir --bin)/pre-commit"
  fi
  if [ -z "$pc" ] || ! "$pc" install; then
    echo "ATTENTION : hook gitleaks NON installé (pre-commit indisponible)." >&2
  fi
}

case "$ARCHETYPE" in
  python-app | data-ml)
    command -v uv >/dev/null 2>&1 || { echo "uv absent : voir scripts/bootstrap-host.sh --doctor" >&2; exit 1; }
    uv sync
    if uv run pre-commit --version >/dev/null 2>&1; then
      uv run pre-commit install
    fi
    ;;
  web-fullstack)
    # Hook d'abord : un échec de l'installation des paquets ne doit pas laisser le dépôt sans scan.
    install_secret_hook
    if command -v pnpm >/dev/null 2>&1; then pnpm install; else npm install; fi
    ;;
  blank)
    install_secret_hook
    ;;
esac

echo "Projet '$NOM' prêt (archétype : $ARCHETYPE, preset MCP : $PRESET)."
echo "Règles propres au projet : $NOM/.claude/CLAUDE.md et $NOM/.claude/skills/."

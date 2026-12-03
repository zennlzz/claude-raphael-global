#!/usr/bin/env bash
# Crée un projet à partir d'un archétype : init-project.sh <nom> [python-app|web-fullstack|data-ml|blank]
set -euo pipefail

usage() {
  echo "Usage: $0 <nom-projet> [python-app|web-fullstack|data-ml|blank]" >&2
  exit 1
}

[ $# -ge 1 ] || usage
NOM="$1"
ARCHETYPE="${2:-python-app}"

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

# Remplacement des jetons (sans sed : un nom ne peut pas injecter de motif)
while IFS= read -r -d '' f; do
  content="$(cat "$f")"
  content="${content//__PROJECT_NAME__/$NOM}"
  content="${content//__PROJECT_DIR__/$PROJECT_DIR}"
  printf '%s\n' "$content" > "$f"
done < <(grep -rl --null -e '__PROJECT_NAME__' -e '__PROJECT_DIR__' . || true)

git init -q

case "$ARCHETYPE" in
  python-app | data-ml)
    command -v uv >/dev/null 2>&1 || { echo "uv absent : voir scripts/bootstrap-host.sh --doctor" >&2; exit 1; }
    uv sync
    if uv run pre-commit --version >/dev/null 2>&1; then
      uv run pre-commit install
    fi
    ;;
  web-fullstack)
    if command -v pnpm >/dev/null 2>&1; then pnpm install; else npm install; fi
    if command -v pre-commit >/dev/null 2>&1; then
      pre-commit install
    else
      echo "pre-commit absent : le hook gitleaks n'est pas installé."
    fi
    ;;
  blank)
    if command -v pre-commit >/dev/null 2>&1; then
      pre-commit install
    else
      echo "pre-commit absent : le hook gitleaks n'est pas installé."
    fi
    ;;
esac

echo "Projet '$NOM' prêt (archétype : $ARCHETYPE, preset MCP : $PRESET)."
echo "Règles propres au projet : $NOM/.claude/CLAUDE.md et $NOM/.claude/skills/."

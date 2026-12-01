#!/usr/bin/env bash
set -euo pipefail

if [ $# -lt 1 ]; then
  echo "Usage: $0 <nom-projet> [data-excel|forecast|app-streamlit]" >&2
  exit 1
fi

NOM="$1"
ESCOUADE="${2:-data-excel}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GLOBAL_REPO="$(dirname "$SCRIPT_DIR")"

case "$ESCOUADE" in
  data-excel|forecast|app-streamlit) ;;
  *)
    echo "Escouade invalide : $ESCOUADE (attendu : data-excel, forecast, app-streamlit)" >&2
    exit 1
    ;;
esac

mkdir -p "$NOM"
cd "$NOM"

sed "s/projet-[a-z-]*/$NOM/g" "$GLOBAL_REPO/templates/$ESCOUADE/pyproject.toml" > pyproject.toml

case "$ESCOUADE" in
  data-excel)    MCP_PRESET="project-excel" ;;
  app-streamlit) MCP_PRESET="project-web-ui" ;;
  forecast)      MCP_PRESET="project-pro-code" ;;
esac
cp "$GLOBAL_REPO/mcp/$MCP_PRESET.mcp.json" .mcp.json
cp "$GLOBAL_REPO/templates/common/.pre-commit-config.yaml" .pre-commit-config.yaml

mkdir -p src tests data
: > src/__init__.py
printf "# %s\n" "$NOM" > README.md
cat > .gitignore << 'EOF'
data/
.venv/
__pycache__/
*.xlsx
!templates/*.xlsx
.code-review-graph/
EOF

git init -q
uv sync
if uv run pre-commit --version >/dev/null 2>&1; then
  uv run pre-commit install
fi
if command -v code-review-graph >/dev/null 2>&1; then
  code-review-graph install
fi
echo "Projet '$NOM' prêt (escouade : $ESCOUADE)."

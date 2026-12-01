#!/usr/bin/env bash
# Usage : bash new-project.sh <data-excel|forecast|app-streamlit> <dossier> [--github]
# Crée le projet avec le pyproject de l'escouade, installe l'environnement uv, ajoute .mcp.json si besoin.
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
squad="${1:?escouade : data-excel | forecast | app-streamlit}"; dir="${2:?dossier du projet}"; shift 2
[ -d "$SRC/squads/$squad" ] || { echo "escouade inconnue : $squad"; exit 1; }
mkdir -p "$dir"; dir="$(cd "$dir" && pwd)"
[ -e "$dir/pyproject.toml" ] || cp "$SRC/squads/$squad/pyproject.toml" "$dir/"
python3 - "$SRC" "$squad" "$dir" "${1:-}" <<'PY'
import json, os, sys
src, squad, dir_, flag = sys.argv[1:5]
out = {"mcpServers": {}}
parts = [os.path.join(src, "squads", squad, ".mcp.json")] + ([os.path.join(src, "squads/_mcp/github.mcp.json")] if flag == "--github" else [])
for p in parts:
    if os.path.exists(p):
        out["mcpServers"].update(json.loads(open(p).read().replace("__DIR__", dir_))["mcpServers"])
if out["mcpServers"] and not os.path.exists(os.path.join(dir_, ".mcp.json")):
    json.dump(out, open(os.path.join(dir_, ".mcp.json"), "w"), indent=2)
PY
[ -z "${NO_SYNC:-}" ] && command -v uv >/dev/null && (cd "$dir" && uv sync)
echo "OK : $squad dans $dir"

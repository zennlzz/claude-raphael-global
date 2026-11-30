#!/usr/bin/env bash
# Active la config au niveau UTILISATEUR (~/.claude), pour tous les projets.
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
C="${CLAUDE_HOME:-$HOME/.claude}"
mkdir -p "$C"

cp "$SRC/statusline.sh" "$C/statusline.sh"

M="<!-- raphael-global -->"
if ! grep -qF "$M" "$C/CLAUDE.md" 2>/dev/null; then
  { printf '\n%s\n' "$M"; cat "$SRC/user/CLAUDE.md"; } >> "$C/CLAUDE.md"
fi

python3 - "$C/settings.json" "$C/statusline.sh" <<'PY'
import json, os, shutil, sys
p, sl = sys.argv[1:3]
s = json.load(open(p)) if os.path.exists(p) else {}
if s:
    shutil.copy(p, p + ".bak")
gh = lambda repo, ref=None: {"source": {"source": "github", "repo": repo, **({"ref": ref} if ref else {})}}
for k, v in {
    "raphael-global": gh("zennlzz/claude-raphael-global"),
    "raphael-perso": gh("zennlzz/agents-claude-raphael"),
    "ecc": gh("affaan-m/ECC", "v2.2.3"),
    "claude-code-skills": gh("alirezarezvani/claude-skills"),
    "ponytail": gh("DietrichGebert/ponytail"),
    "caveman": gh("JuliusBrussee/caveman"),
    "claude-hud": gh("jarrodwatts/claude-hud"),
    "superpowers-marketplace": gh("obra/superpowers-marketplace"),
    "anthropic-agent-skills": gh("anthropics/skills"),
    "claude-code-workflows": gh("wshobson/agents"),
    "planning-with-files": gh("OthmanAdi/planning-with-files"),
    "openai-codex": gh("openai/codex-plugin-cc"),
}.items():
    s.setdefault("extraKnownMarketplaces", {}).setdefault(k, v)
plugins = """raphael-core@raphael-global boite-a-outils-raphael@raphael-perso ecc@ecc
engineering-skills@claude-code-skills engineering-advanced-skills@claude-code-skills product-skills@claude-code-skills
marketing-skills@claude-code-skills ra-qm-skills@claude-code-skills pm-skills@claude-code-skills
c-level-skills@claude-code-skills business-growth-skills@claude-code-skills finance-skills@claude-code-skills
ponytail@ponytail caveman@caveman claude-hud@claude-hud
claude-code-setup@anthropic-plugin-directory claude-md-management@anthropic-plugin-directory
securitymaxxing@anthropic-plugin-directory playwright@anthropic-plugin-directory
context7@anthropic-plugin-directory commit-commands@anthropic-plugin-directory
superpowers@superpowers-marketplace document-skills@anthropic-agent-skills
python-development@claude-code-workflows developer-essentials@claude-code-workflows security-scanning@claude-code-workflows
planning-with-files@planning-with-files codex@openai-codex""".split()
s.setdefault("statusLine", {"type": "command", "command": f"bash {sl}", "padding": 0})
for x in plugins:
    s.setdefault("enabledPlugins", {}).setdefault(x, True)
json.dump(s, open(p, "w"), indent=2, ensure_ascii=False)
PY
echo "OK : marketplaces, plugins et règle de routage activés dans $C"

# Serveur MCP Excel (haris-musa/excel-mcp-server) : seulement si EXCEL_DIR est défini, claude et uvx sont présents.
# Exemple : EXCEL_DIR="$HOME/Documents/excel" bash install.sh
if [ -n "${EXCEL_DIR:-}" ] && command -v claude >/dev/null && command -v uvx >/dev/null; then
  claude mcp add excel --scope user -- uvx excel-mcp-server stdio --allow-dir "$EXCEL_DIR" \
    || echo "MCP excel : déjà ajouté ou échec, voir 'claude mcp list'"
else
  echo "MCP excel ignoré : définir EXCEL_DIR et installer uv + claude pour l'activer"
fi

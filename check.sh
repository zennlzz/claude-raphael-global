#!/usr/bin/env bash
# Test de la config : bash check.sh   (lecture seule, ne modifie rien)
C="${CLAUDE_HOME:-$HOME/.claude}"; D="$(cd "$(dirname "$0")" && pwd)"
P=0; F=0; S=0
ok(){ printf '  OK    %s\n' "$1"; P=$((P+1)); }
ko(){ printf '  ECHEC %s  -> %s\n' "$1" "$2"; F=$((F+1)); }
sk(){ printf '  -     %s (optionnel, absent)\n' "$1"; S=$((S+1)); }
has(){ command -v "$1" >/dev/null 2>&1; }

echo "== 1. Les 50 dépôts répondent sur GitHub"
while read -r r; do
  [ -z "$r" ] && continue
  c=$(curl -s -o /dev/null -w '%{http_code}' --max-time 15 --retry 2 --retry-delay 2 "https://github.com/$r")
  [ "$c" = 200 ] && ok "$r" || ko "$r" "HTTP $c"
done < "$D/repos.txt"

echo "== 2. Config Claude Code ($C)"
[ -f "$C/settings.json" ] && ok "settings.json" || ko "settings.json" "lancer install.sh"
grep -qF "raphael-global" "$C/CLAUDE.md" 2>/dev/null && ok "CLAUDE.md : règles de routage" || ko "CLAUDE.md" "lancer install.sh"
python3 - "$C/settings.json" <<'PY'
import json, sys, os
try: s = json.load(open(sys.argv[1]))
except Exception as e: print("  ECHEC settings.json illisible ->", e); sys.exit()
ep = s.get("enabledPlugins", {}); mk = s.get("extraKnownMarketplaces", {})
print(f"  OK    {len(ep)} plugins activés, {len(mk)} marketplaces")
print("  OK    status line configurée" if "statusLine" in s else "  ECHEC status line -> lancer install.sh")
print("  ECHEC superpowers encore activé -> relancer install.sh" if any("superpowers" in k for k in ep) else "  OK    superpowers retiré")
inst = os.path.expanduser(os.path.dirname(sys.argv[1]) + "/plugins/installed_plugins.json")
if not os.path.exists(inst): print("  -     plugins pas encore téléchargés : redémarrer Claude Code puis relancer ce test")
else:
    t = open(inst).read(); miss = [k for k in ep if k.split("@")[0] not in t]
    print("  OK    tous les plugins sont téléchargés" if not miss else "  ECHEC plugins manquants -> " + ", ".join(miss))
PY

echo "== 3. Outils"
if has python3; then v=$(python3 -c 'import sys;print("%d.%d"%sys.version_info[:2])'); python3 -c 'import sys;sys.exit(sys.version_info<(3,10))' && ok "python3 $v" || ko "python3 $v" "il faut 3.10 ou plus"; else ko python3 "absent"; fi
has markitdown && markitdown --help >/dev/null 2>&1 && ok "markitdown" || ko markitdown "bash tools.sh puis ~/.local/bin dans le PATH"
has codex && codex --version >/dev/null 2>&1 && ok "codex CLI" || ko "codex CLI" "brew install --cask codex"
has claude && ok "claude $(claude --version 2>/dev/null | head -1)" || ko claude "absent du PATH"
has uv && ok "uv" || ko uv "brew install uv"
has npx && ok "npx (status line, ccusage)" || ko npx "brew install node"
has npx && { timeout 60 npx -y ccusage --help >/dev/null 2>&1 && ok "ccusage" || ko ccusage "npx -y ccusage a échoué"; }
has claude-monitor && claude-monitor --help >/dev/null 2>&1 && ok "claude-monitor" || sk "claude-monitor (uv tool install claude-monitor)"
{ ls /Applications 2>/dev/null | grep -qi "token.monitor" || { has brew && brew list --cask token-monitor >/dev/null 2>&1; }; } && ok "token-monitor" || ko token-monitor "brew install --cask token-monitor"
{ ls /Applications 2>/dev/null | grep -qi "claude.devtools" || { has brew && brew list --cask claude-devtools >/dev/null 2>&1; }; } && ok "claude-devtools" || sk "claude-devtools"
has claude && claude mcp list 2>/dev/null | grep -qi excel && ok "MCP excel" || sk "MCP excel (EXCEL_DIR=... bash install.sh)"
[ -f "$C/hooks/subagent-log.py" ] || [ -d "$C/plugins" ] && ok "hook sous-agents (plugin raphael-core ou ~/.claude/hooks)" || ko "hook sous-agents" "installer raphael-core"
[ -s "$C/subagent-log.tsv" ] && ok "journal des sous-agents ($(wc -l < "$C/subagent-log.tsv") lignes)" || sk "journal vide : il se remplit au premier sous-agent lancé"

echo "== 4. Bibliothèques Python (optionnelles)"
for m in streamlit duckdb pandas polars pydantic marimo pandera xlwings prophet darts statsforecast; do
  python3 -c "import $m" 2>/dev/null && ok "$m" || sk "$m"
done
echo
echo "Résultat : $P OK, $F ECHEC, $S optionnels absents"
[ "$F" -eq 0 ]

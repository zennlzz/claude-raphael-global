#!/usr/bin/env bash
# Test de la config : bash check.sh   (lecture seule, ne modifie rien)
C="${CLAUDE_HOME:-$HOME/.claude}"; D="$(cd "$(dirname "$0")" && pwd)"
P=0; F=0; S=0
ok(){ printf '  OK    %s\n' "$1"; P=$((P+1)); }
ko(){ printf '  ECHEC %s  -> %s\n' "$1" "$2"; F=$((F+1)); }
sk(){ printf '  -     %s (optionnel, absent)\n' "$1"; S=$((S+1)); }
has(){ command -v "$1" >/dev/null 2>&1; }

echo "== 1. Les dépôts de repos.txt répondent sur GitHub"
while read -r r; do
  case "$r" in ""|\#*) continue;; esac
  c=$(curl -s -o /dev/null -w '%{http_code}' --max-time 15 --retry 2 --retry-delay 2 "https://github.com/$r")
  [ "$c" = 200 ] && ok "$r" || ko "$r" "HTTP $c"
done < "$D/repos.txt"

echo "== 2. Noyau Claude Code ($C)"
[ -f "$C/settings.json" ] && ok "settings.json" || ko "settings.json" "lancer install.sh"
[ -L "$C/CLAUDE.md" ] && ok "CLAUDE.md lié au dépôt" || ko "CLAUDE.md" "lancer install.sh"
[ -L "$C/skills" ] && ok "skills lié au dépôt" || ko "skills" "lancer install.sh"
python3 - "$C/settings.json" <<'PY'
import json, sys, os
try: s = json.load(open(sys.argv[1]))
except Exception as e: print("  ECHEC settings.json illisible ->", e); sys.exit()
ep = s.get("enabledPlugins", {})
core = ["raphael-core@raphael-global", "document-skills@anthropic-agent-skills", "claude-hud@claude-hud", "codex@openai-codex", "planning-with-files@planning-with-files", "python-development@claude-code-workflows", "comprehensive-review@claude-code-workflows"]
for k in core: print(f"  OK    plugin {k}" if ep.get(k) else f"  ECHEC plugin {k} -> lancer install.sh")
extra = [k for k in ep if k not in core + ["boite-a-outils-raphael@raphael-perso"]]
print(f"  OK    aucun plugin en trop" if not extra else f"  -     {len(extra)} autres plugins activés : " + ", ".join(extra))
print("  OK    claude-hud pilote la status line" if "claude-hud" in json.dumps(s.get("statusLine", {})) else "  -     status line pas encore réglée : taper /claude-hud:setup dans Claude Code")
inst = os.path.dirname(sys.argv[1]) + "/plugins/installed_plugins.json"
if not os.path.exists(inst): print("  -     plugins pas encore téléchargés : redémarrer Claude Code puis relancer ce test")
else:
    t = open(inst).read(); miss = [k for k in core if k.split("@")[0] not in t]
    print("  OK    plugins du noyau téléchargés" if not miss else "  ECHEC plugins manquants -> " + ", ".join(miss) + " (si le format du fichier a changé, ignorer)")
PY

echo "== 3. Outils du noyau"
if has python3; then v=$(python3 -c 'import sys;print("%d.%d"%sys.version_info[:2])'); python3 -c 'import sys;sys.exit(sys.version_info<(3,11))' && ok "python3 $v" || ko "python3 $v" "spec-kit demande 3.11 ou plus : brew install python"; else ko python3 "absent"; fi
has claude && ok "claude $(claude --version 2>/dev/null | head -1)" || ko claude "absent du PATH"
has uv && ok "uv" || ko uv "brew install uv"
has markitdown && markitdown --help >/dev/null 2>&1 && ok "markitdown" || ko markitdown "bash tools.sh, ~/.local/bin dans le PATH"
has specify && ok "specify (spec-kit)" || ko specify "bash tools.sh"
has claude-monitor && ok "claude-monitor" || ko claude-monitor "bash tools.sh"
has code-review-graph && ok "code-review-graph" || ko code-review-graph "bash tools.sh"
has npx && { timeout 60 npx -y ccusage --help >/dev/null 2>&1 && ok "ccusage" || ko ccusage "npx -y ccusage a échoué"; } || ko npx "brew install node"
[ -f "$C/hooks/subagent-log.py" ] || [ -d "$C/plugins" ] && ok "hook sous-agents (via raphael-core)" || ko "hook sous-agents" "installer raphael-core"
[ -s "$C/subagent-log.tsv" ] && ok "journal des sous-agents ($(wc -l < "$C/subagent-log.tsv") lignes)" || sk "journal vide : il se remplit au premier sous-agent lancé"
has codex && ok "codex CLI" || ko "codex CLI" "brew install --cask codex puis codex login"
has claude && claude mcp list 2>/dev/null | grep -qi context7 && ok "MCP context7" || ko "MCP context7" "claude mcp add context7 --scope user -- npx -y @upstash/context7-mcp"
[ -d "$HOME/tools/Claude-Code-Agent-Monitor" ] && ok "Agent-Monitor cloné" || sk "Agent-Monitor (~/tools, Node 22.22+)"

echo "== 3b. Extension Cockpit Pro (optionnel)"
for t in tmux gh lazygit yazi gitleaks cs gemini harlequin serena zellij; do
  has "$t" && ok "$t" || sk "$t"
done

echo "== 4. Escouades (par projet, dans un dossier de projet : uv run python -c 'import ...')"
for m in polars duckdb pydantic pandera xlwings marimo statsforecast mlforecast streamlit st_aggrid streamlit_echarts; do
  python3 -c "import $m" 2>/dev/null && ok "$m (python global)" || sk "$m"
done
echo
echo "Résultat : $P OK, $F ECHEC, $S optionnels absents"
[ "$F" -eq 0 ]

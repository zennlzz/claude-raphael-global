#!/usr/bin/env bash
# Config globale au niveau UTILISATEUR (~/.claude) : CLAUDE.md et skills liés au dépôt, plugins du noyau, MCP context7.
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
C="${CLAUDE_HOME:-$HOME/.claude}"
D="$(date +%Y%m%d-%H%M%S)"
mkdir -p "$C"

# link <source> <cible> : sauvegarde horodatée de la cible si elle existe et n'est pas déjà ce lien
link() {
  if [ -L "$2" ] && [ "$(readlink "$2")" = "$1" ]; then return; fi
  if [ -e "$2" ] || [ -L "$2" ]; then mv "$2" "$2.$D.bak"; fi
  ln -s "$1" "$2"
}
link "$SRC/CLAUDE.md" "$C/CLAUDE.md"
link "$SRC/skills" "$C/skills"

python3 - "$C/settings.json" <<'PY'
import json, os, shutil, sys, time
p = sys.argv[1]
s = json.load(open(p)) if os.path.exists(p) else {}
if s:
    shutil.copy(p, p + "." + time.strftime("%Y%m%d-%H%M%S") + ".bak")
gh = lambda repo: {"source": {"source": "github", "repo": repo}}
mk = s.setdefault("extraKnownMarketplaces", {})
for k, v in {"raphael-global": gh("zennlzz/claude-raphael-global"), "raphael-perso": gh("zennlzz/agents-claude-raphael"),
             "anthropic-agent-skills": gh("anthropics/skills"), "claude-hud": gh("jarrodwatts/claude-hud"),
             "openai-codex": gh("openai/codex-plugin-cc"), "planning-with-files": gh("OthmanAdi/planning-with-files"),
             "claude-code-workflows": gh("wshobson/agents")}.items():
    mk.setdefault(k, v)
ep = s.setdefault("enabledPlugins", {})
for x in ("raphael-core@raphael-global", "boite-a-outils-raphael@raphael-perso", "document-skills@anthropic-agent-skills",
          "claude-hud@claude-hud", "codex@openai-codex", "planning-with-files@planning-with-files",
          "python-development@claude-code-workflows", "comprehensive-review@claude-code-workflows"):
    ep.setdefault(x, True)
# retiré : packs et doublons des anciennes versions ; context7 passe en MCP utilisateur (pas de double chargement)
for x in ("ecc@ecc ponytail@ponytail caveman@caveman claude-code-setup@anthropic-plugin-directory "
          "claude-md-management@anthropic-plugin-directory securitymaxxing@anthropic-plugin-directory "
          "playwright@anthropic-plugin-directory commit-commands@anthropic-plugin-directory "
          "superpowers@superpowers-marketplace developer-essentials@claude-code-workflows "
          "security-scanning@claude-code-workflows context7@anthropic-plugin-directory").split():
    ep.pop(x, None)
for x in [k for k in ep if k.endswith("@claude-code-skills")]:
    ep.pop(x)
for x in ("ecc", "claude-code-skills", "ponytail", "caveman", "superpowers-marketplace"):
    mk.pop(x, None)
if "statusline.sh" in s.get("statusLine", {}).get("command", ""):
    s.pop("statusLine")  # la status line passe à claude-hud : /claude-hud:setup
json.dump(s, open(p, "w"), indent=2, ensure_ascii=False)
PY

# MCP utilisateur context7 (sauté si CLAUDE_HOME est défini : la CLI ne l'utiliserait pas)
if [ -z "${CLAUDE_HOME:-}" ] && command -v claude >/dev/null 2>&1; then
  claude mcp get context7 >/dev/null 2>&1 || claude mcp add context7 --scope user -- npx -y @upstash/context7-mcp
else
  echo "MCP context7 non configuré ici : claude mcp add context7 --scope user -- npx -y @upstash/context7-mcp"
fi
echo "OK : config globale dans $C. Redémarre Claude Code, puis /claude-hud:setup et /codex:setup"

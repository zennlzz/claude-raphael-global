#!/usr/bin/env bash
# Noyau léger au niveau UTILISATEUR (~/.claude). Les escouades s'activent par projet : new-project.sh
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
C="${CLAUDE_HOME:-$HOME/.claude}"
mkdir -p "$C"

python3 - "$C/CLAUDE.md" "$SRC/user/CLAUDE.md" <<'PY'
import os, sys
dst, src = sys.argv[1:3]
a, b = "<!-- raphael-global -->", "<!-- /raphael-global -->"
t = open(dst, encoding="utf-8").read() if os.path.exists(dst) else ""
if a in t:  # ancien bloc : jusqu'au marqueur de fin, sinon jusqu'à la fin du fichier (anciennes versions)
    i = t.index(a); j = t.find(b, i)
    t = t[:i] + (t[j + len(b):] if j >= 0 else "")
t = t.rstrip() + "\n\n" + a + "\n" + open(src, encoding="utf-8").read().rstrip() + "\n" + b + "\n"
open(dst, "w", encoding="utf-8").write(t)
PY

python3 - "$C/settings.json" <<'PY'
import json, os, shutil, sys
p = sys.argv[1]
s = json.load(open(p)) if os.path.exists(p) else {}
if s:
    shutil.copy(p, p + ".bak")
gh = lambda repo: {"source": {"source": "github", "repo": repo}}
mk = s.setdefault("extraKnownMarketplaces", {})
for k, v in {"raphael-global": gh("zennlzz/claude-raphael-global"), "raphael-perso": gh("zennlzz/agents-claude-raphael"),
             "anthropic-agent-skills": gh("anthropics/skills"), "claude-hud": gh("jarrodwatts/claude-hud"),
             "openai-codex": gh("openai/codex-plugin-cc")}.items():  # openai-codex : défini, plugin activé à la demande
    mk.setdefault(k, v)
ep = s.setdefault("enabledPlugins", {})
for x in ("raphael-core@raphael-global", "boite-a-outils-raphael@raphael-perso", "document-skills@anthropic-agent-skills",
          "context7@anthropic-plugin-directory", "claude-hud@claude-hud"):
    ep.setdefault(x, True)
# retiré du noyau : les méga-packs et doublons des anciennes versions de ce script
for x in ("ecc@ecc ponytail@ponytail caveman@caveman claude-code-setup@anthropic-plugin-directory "
          "claude-md-management@anthropic-plugin-directory securitymaxxing@anthropic-plugin-directory "
          "playwright@anthropic-plugin-directory commit-commands@anthropic-plugin-directory "
          "superpowers@superpowers-marketplace python-development@claude-code-workflows "
          "developer-essentials@claude-code-workflows security-scanning@claude-code-workflows "
          "planning-with-files@planning-with-files codex@openai-codex").split():
    ep.pop(x, None)
for x in [k for k in ep if k.endswith("@claude-code-skills")]:
    ep.pop(x)
for x in ("ecc", "claude-code-skills", "ponytail", "caveman", "claude-code-workflows", "planning-with-files", "superpowers-marketplace"):
    mk.pop(x, None)
if "statusline.sh" in s.get("statusLine", {}).get("command", ""):
    s.pop("statusLine")  # la status line passe à claude-hud : /claude-hud:setup
json.dump(s, open(p, "w"), indent=2, ensure_ascii=False)
PY
echo "OK : noyau installé dans $C. Redémarre Claude Code, puis tape /claude-hud:setup"

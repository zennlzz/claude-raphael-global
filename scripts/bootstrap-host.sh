#!/usr/bin/env bash
# Poste hôte (macOS ou Linux) : --doctor (défaut, lecture seule) ou --install. Option : --with-monitor.
# Fermer Claude Code avant --install : il réécrit ~/.claude.json.
set -euo pipefail

MODE="doctor"
WITH_MONITOR=0
for arg in "$@"; do
  case "$arg" in
    --doctor) MODE="doctor" ;;
    --install) MODE="install" ;;
    --with-monitor) WITH_MONITOR=1 ;;
    -h | --help)
      sed -n '2,3p' "$0"
      exit 0
      ;;
    *)
      echo "Option inconnue : $arg" >&2
      exit 2
      ;;
  esac
done

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLAUDE_DIR="${CLAUDE_HOME:-$HOME/.claude}"
CLAUDE_JSON="${CLAUDE_JSON:-$HOME/.claude.json}"
CONFIG="$REPO/config/core.json"
TS="$(date +%Y%m%d-%H%M%S)"
OK=0
KO=0
OPT=0

ok() { printf '  OK    %s\n' "$1"; OK=$((OK + 1)); }
ko() { printf '  ECHEC %s -> %s\n' "$1" "$2"; KO=$((KO + 1)); }
opt() { printf '  -     %s (optionnel, absent)\n' "$1"; OPT=$((OPT + 1)); }
has() { command -v "$1" >/dev/null 2>&1; }
cfg_list() { python3 -c 'import json,sys; print("\n".join(json.load(open(sys.argv[1], encoding="utf-8"))[sys.argv[2]]))' "$CONFIG" "$1"; }

backup() {
  if [ -e "$1" ]; then cp -p "$1" "$1.$TS.bak"; fi
}

# link <source> <cible> : sauvegarde horodatée de la cible si elle existe et n'est pas déjà ce lien
link() {
  if [ -L "$2" ] && [ "$(readlink "$2")" = "$1" ]; then return 0; fi
  if [ -e "$2" ] || [ -L "$2" ]; then mv "$2" "$2.$TS.bak"; fi
  ln -s "$1" "$2"
}

install_tools() {
  has python3 || { echo "python3 absent : installer Python 3 d'abord." >&2; exit 1; }
  has uv || { echo "uv absent : brew install uv (ou https://docs.astral.sh/uv/)." >&2; exit 1; }
  local spec
  local -a parts
  while IFS= read -r spec; do
    read -r -a parts <<<"$spec"
    echo "uv tool install ${parts[*]}"
    uv tool install "${parts[@]}"
  done < <(cfg_list uvTools)

  if has npm; then
    local pkg
    while IFS= read -r pkg; do
      echo "npm install -g $pkg"
      npm install -g "$pkg"
    done < <(cfg_list npmGlobal)
  else
    echo "npm absent : installer Node.js (ccusage et gemini-cli ignorés)."
  fi

  if has brew; then
    local formula
    while IFS= read -r formula; do
      if ! brew list --formula "$formula" >/dev/null 2>&1; then brew install "$formula"; fi
    done < <(cfg_list brew)
    if has claude-squad && ! has cs; then
      ln -s "$(command -v claude-squad)" "$(dirname "$(command -v claude-squad)")/cs"
    fi
  else
    echo "Homebrew absent : installer à la main : $(cfg_list brew | tr '\n' ' ')"
  fi
}

install_monitor() {
  local dir="$HOME/tools/Claude-Code-Agent-Monitor"
  if [ -d "$dir" ]; then echo "Agent-Monitor déjà présent : $dir"; return 0; fi
  if has node && [ "$(node -p 'process.versions.node.split(".")[0]')" -ge 22 ]; then
    mkdir -p "$HOME/tools"
    git clone https://github.com/hoangsonww/Claude-Code-Agent-Monitor.git "$dir"
    (cd "$dir" && npm run setup)
  else
    echo "Agent-Monitor ignoré : Node 22.22 ou plus requis."
  fi
}

sync_config() {
  mkdir -p "$CLAUDE_DIR"
  backup "$CLAUDE_JSON"
  backup "$CLAUDE_DIR/settings.json"
  link "$REPO/CLAUDE.md" "$CLAUDE_DIR/CLAUDE.md"
  link "$REPO/skills" "$CLAUDE_DIR/skills"
  python3 - "$CONFIG" "$CLAUDE_DIR/settings.json" "$CLAUDE_JSON" "$REPO/mcp/global.mcp.json" <<'PY'
import json, os, sys

cfg_p, settings_p, cjson_p, mcp_p = sys.argv[1:5]


def load(p):
    return json.load(open(p, encoding="utf-8")) if os.path.exists(p) else {}


def save(p, data):
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
        f.write("\n")


cfg = load(cfg_p)
s = load(settings_p)
mk = s.setdefault("extraKnownMarketplaces", {})
for name, repo in cfg["marketplaces"].items():
    mk.setdefault(name, {"source": {"source": "github", "repo": repo}})
ep = s.setdefault("enabledPlugins", {})
for p in cfg["enabledPlugins"]:
    ep.setdefault(p, True)
for p in cfg["removePlugins"]:
    ep.pop(p, None)
for suffix in cfg["removePluginSuffixes"]:
    for k in [k for k in ep if k.endswith(suffix)]:
        ep.pop(k)
for m in cfg["removeMarketplaces"]:
    mk.pop(m, None)
if "statusline.sh" in s.get("statusLine", {}).get("command", ""):
    s.pop("statusLine")
save(settings_p, s)

j = load(cjson_p)
servers = j.setdefault("mcpServers", {})
for name, srv in load(mcp_p)["mcpServers"].items():
    servers.setdefault(name, srv)
save(cjson_p, j)
PY
}

doctor() {
  echo "== Outils requis"
  local t
  for t in git python3 uv node npm claude; do
    if has "$t"; then ok "$t"; else ko "$t" "à installer (--install ou gestionnaire de paquets)"; fi
  done
  echo "== Outils du socle"
  for t in markitdown specify claude-monitor code-review-graph serena harlequin ccusage gemini; do
    if has "$t"; then ok "$t"; else ko "$t" "bash scripts/bootstrap-host.sh --install"; fi
  done
  echo "== Confort (optionnel)"
  for t in tmux gh lazygit yazi gitleaks cs; do
    if has "$t"; then ok "$t"; else opt "$t"; fi
  done
  echo "== Configuration ($CLAUDE_DIR)"
  if [ "$(readlink "$CLAUDE_DIR/CLAUDE.md" 2>/dev/null || true)" = "$REPO/CLAUDE.md" ]; then ok "CLAUDE.md lié au dépôt"; else ko "CLAUDE.md" "--install"; fi
  if [ "$(readlink "$CLAUDE_DIR/skills" 2>/dev/null || true)" = "$REPO/skills" ]; then ok "skills lié au dépôt"; else ko "skills" "--install"; fi
  local missing
  missing="$(python3 - "$CONFIG" "$CLAUDE_DIR/settings.json" "$CLAUDE_JSON" <<'PY'
import json, os, sys

cfg_p, settings_p, cjson_p = sys.argv[1:4]


def load(p):
    try:
        return json.load(open(p, encoding="utf-8"))
    except (OSError, ValueError):
        return {}


cfg = load(cfg_p)
ep = load(settings_p).get("enabledPlugins", {})
for p in cfg["enabledPlugins"]:
    if not ep.get(p):
        print("plugin non activé : " + p)
for p in cfg["removePlugins"]:
    if p in ep:
        print("plugin à retirer : " + p)
if "context7" not in load(cjson_p).get("mcpServers", {}):
    print("MCP context7 absent de ~/.claude.json")
PY
)"
  if [ -z "$missing" ]; then
    ok "plugins et MCP global conformes à config/core.json"
  else
    while IFS= read -r line; do ko "$line" "--install"; done <<<"$missing"
  fi
  echo "== Dépôt"
  if python3 "$REPO/scripts/validate.py" >/dev/null 2>&1; then ok "validate.py"; else ko "validate.py" "python3 scripts/validate.py"; fi
  if has gitleaks; then
    if gitleaks dir "$REPO" >/dev/null 2>&1; then ok "gitleaks dir"; else ko "gitleaks dir" "fuite possible : gitleaks dir $REPO"; fi
    if gitleaks git "$REPO" >/dev/null 2>&1; then ok "gitleaks git (historique)"; else ko "gitleaks git" "fuite possible : gitleaks git $REPO"; fi
  else
    ko "gitleaks" "scan de secrets impossible : brew install gitleaks"
  fi
  echo
  echo "Résultat : $OK OK, $KO ECHEC, $OPT optionnels absents"
  [ "$KO" -eq 0 ]
}

if [ "$MODE" = "install" ]; then
  install_tools
  sync_config
  if [ "$WITH_MONITOR" -eq 1 ]; then install_monitor; fi
  echo "== Auto-diagnostic final"
fi
doctor

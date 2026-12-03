#!/usr/bin/env bash
# Poste hôte (macOS ou Linux) : --doctor (défaut, lecture seule) ou --install. Options : --with-monitor,
# --purge (retire les plugins listés dans config/core.json), --replace-statusline (remplace ta barre par
# claude-hud). Fermer Claude Code avant --install.
set -euo pipefail

MODE="doctor"
WITH_MONITOR=0
PURGE=0
REPLACE_STATUSLINE=""
for arg in "$@"; do
  case "$arg" in
    --doctor) MODE="doctor" ;;
    --install) MODE="install" ;;
    --with-monitor) WITH_MONITOR=1 ;;
    --purge) PURGE=1 ;;
    --replace-statusline) REPLACE_STATUSLINE=1 ;;
    -h | --help)
      sed -n '2,4p' "$0"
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

# Le CLAUDE.md personnel n'est jamais remplacé : on y ajoute une ligne d'import (espaces échappés).
IMPORT_LINE="@${REPO// /\\ }/CLAUDE.md"

claude_md_ok() {
  [ "$(readlink "$CLAUDE_DIR/CLAUDE.md" 2>/dev/null || true)" = "$REPO/CLAUDE.md" ] ||
    grep -qxF -- "$IMPORT_LINE" "$CLAUDE_DIR/CLAUDE.md" 2>/dev/null
}

add_import() {
  if claude_md_ok; then return 0; fi
  backup "$CLAUDE_DIR/CLAUDE.md"
  printf '\n%s\n' "$IMPORT_LINE" >>"$CLAUDE_DIR/CLAUDE.md"
}

# Un lien par skill du dépôt : les skills personnels restent en place.
# Un homonyme est déplacé hors de skills/, pour ne pas être chargé deux fois.
link_skills() {
  local src dest
  if [ "$(readlink "$CLAUDE_DIR/skills" 2>/dev/null || true)" = "$REPO/skills" ]; then return 0; fi
  mkdir -p "$CLAUDE_DIR/skills"
  for src in "$REPO"/skills/*; do
    dest="$CLAUDE_DIR/skills/$(basename "$src")"
    if [ "$(readlink "$dest" 2>/dev/null || true)" = "$src" ]; then continue; fi
    if [ -e "$dest" ] || [ -L "$dest" ]; then
      mkdir -p "$CLAUDE_DIR/skills-backup"
      mv "$dest" "$CLAUDE_DIR/skills-backup/$(basename "$src").$TS"
    fi
    ln -s "$src" "$dest"
  done
}

skills_ok() {
  local src
  for src in "$REPO"/skills/*; do
    [ -f "$CLAUDE_DIR/skills/$(basename "$src")/SKILL.md" ] || return 1
  done
}

FAILURES=()

fail() {
  FAILURES+=("$1")
  echo "ECHEC (on continue) : $1" >&2
}

# try <commande...> : un échec est noté, jamais fatal. stdin fermé pour ne pas avaler les listes lues en boucle.
try() { "$@" </dev/null || fail "$*"; }

has_mise() { has mise || [ -x "$HOME/.local/bin/mise" ]; }

# mise : binaire officiel figé et vérifié. La formule Homebrew compile Rust et LLVM sur un préfixe non standard.
install_mise() {
  if has_mise; then return 0; fi
  local target version sha tmp
  # shortcut: binaires glibc seulement, ajouter les variantes -musl si un poste Alpine apparaît.
  case "$(uname -s)/$(uname -m)" in
    Darwin/arm64) target=macos-arm64 ;;
    Darwin/x86_64) target=macos-x64 ;;
    Linux/x86_64) target=linux-x64 ;;
    Linux/aarch64) target=linux-arm64 ;;
    *)
      fail "mise : système non pris en charge ($(uname -s)/$(uname -m)), rien n'est téléchargé"
      return 0
      ;;
  esac
  read -r version sha < <(python3 -c 'import json,sys; m=json.load(open(sys.argv[1], encoding="utf-8"))["mise"]; print(m["version"], m["sha256"][sys.argv[2]])' "$CONFIG" "$target")
  tmp="$(mktemp)"
  if curl -fsSL -o "$tmp" "https://github.com/jdx/mise/releases/download/v$version/mise-v$version-$target" &&
    python3 -c 'import hashlib,sys; sys.exit(hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest() != sys.argv[2])' "$tmp" "$sha"; then
    mkdir -p "$HOME/.local/bin"
    chmod 755 "$tmp"
    mv "$tmp" "$HOME/.local/bin/mise"
    echo "mise $version installé dans ~/.local/bin"
  else
    rm -f "$tmp"
    fail "mise $version : téléchargement ou empreinte SHA-256"
  fi
}

install_tools() {
  # python3 lit config/core.json : sans lui, rien n'est possible.
  has python3 || { echo "python3 absent : installer Python 3 d'abord." >&2; exit 1; }
  install_mise
  local spec
  local -a parts
  if has uv; then
    while IFS= read -r spec; do
      read -r -a parts <<<"$spec"
      echo "uv tool install ${parts[*]}"
      try uv tool install "${parts[@]}"
    done < <(cfg_list uvTools)
  else
    fail "uv absent : brew install uv (ou https://docs.astral.sh/uv/)"
  fi

  if has npm; then
    local pkg
    while IFS= read -r pkg; do
      echo "npm install -g $pkg"
      try npm install -g "$pkg"
    done < <(cfg_list npmGlobal)
  else
    fail "npm absent : installer Node.js (ccusage, gemini-cli et repomix ignorés)"
  fi

  if has brew; then
    local formula
    while IFS= read -r formula; do
      if ! brew list --formula "$formula" </dev/null >/dev/null 2>&1; then try brew install "$formula"; fi
    done < <(cfg_list brew)
    if [ "$(uname -s)" = Darwin ]; then
      while IFS= read -r formula; do
        if ! brew list --cask "$formula" </dev/null >/dev/null 2>&1; then try brew install --cask "$formula"; fi
      done < <(cfg_list cask)
    fi
    if has claude-squad && ! has cs; then
      try ln -s "$(command -v claude-squad)" "$(dirname "$(command -v claude-squad)")/cs"
    fi
  else
    fail "Homebrew absent : installer à la main : $(cfg_list brew | tr '\n' ' ')"
  fi
}

# claude, pointé sur CLAUDE_HOME seulement s'il est défini : forcer ~/.claude changerait le fichier lu.
claude_cli() {
  if [ -n "${CLAUDE_HOME:-}" ]; then
    CLAUDE_CONFIG_DIR="$CLAUDE_HOME" claude "$@"
  else
    claude "$@"
  fi
}

# list_ids <clé> : lit un « claude plugin ... list --json » sur stdin et rend une valeur par ligne.
list_ids() {
  python3 -c 'import json,sys
try:
    print("\n".join(str(item.get(sys.argv[1], "")) for item in json.load(sys.stdin)))
except (ValueError, AttributeError):
    pass' "$1"
}

# Marketplaces puis plugins de config/core.json : ajout ou mise à jour, sans jamais réactiver un plugin désactivé.
install_plugins() {
  if ! has claude; then
    fail "CLI claude absente : plugins non installés"
    return 0
  fi
  local known installed name source plugin
  known="$(claude_cli plugin marketplace list --json </dev/null 2>/dev/null | list_ids name || true)"
  while IFS=$'\t' read -r name source; do
    if [ "${source:0:1}" = "/" ]; then
      # Marketplace locale : (re)déclarer le chemin du dépôt est sans effet s'il est déjà bon.
      try claude_cli plugin marketplace add "$source"
    elif grep -qxF -- "$name" <<<"$known"; then
      try claude_cli plugin marketplace update "$name"
    else
      try claude_cli plugin marketplace add "$source"
    fi
  done < <(python3 -c 'import json,os,sys
cfg = json.load(open(sys.argv[1], encoding="utf-8"))
local = cfg.get("localMarketplaces", {})
for name, repo in cfg["marketplaces"].items():
    path = os.path.normpath(os.path.join(sys.argv[2], local[name])) if name in local else repo
    print(name + "\t" + path)' "$CONFIG" "$REPO")
  installed="$(claude_cli plugin list --json </dev/null 2>/dev/null | list_ids id || true)"
  while IFS= read -r plugin; do
    if grep -qxF -- "$plugin" <<<"$installed"; then
      try claude_cli plugin update "$plugin"
    else
      try claude_cli plugin install "$plugin" --scope user
    fi
  done < <(cfg_list enabledPlugins)
}

install_monitor() {
  local dir="$HOME/tools/Claude-Code-Agent-Monitor"
  if [ -d "$dir" ]; then echo "Agent-Monitor déjà présent : $dir"; return 0; fi
  if has node && [ "$(node -p 'process.versions.node.split(".")[0]')" -ge 22 ]; then
    local repo commit
    read -r repo commit < <(python3 -c 'import json,sys; m=json.load(open(sys.argv[1], encoding="utf-8"))["agentMonitor"]; print(m["repo"], m["commit"])' "$CONFIG")
    mkdir -p "$HOME/tools"
    # Commit figé : rien de publié depuis n'est exécuté.
    if git clone "$repo" "$dir" && git -C "$dir" checkout -q "$commit"; then
      (cd "$dir" && npm run setup) </dev/null || fail "Agent-Monitor : npm run setup"
    else
      fail "Agent-Monitor : clone ou commit $commit"
    fi
  else
    fail "Agent-Monitor ignoré : Node 22.22 ou plus requis"
  fi
}

# Node 22.12 ou plus : exigé par context7 (20.18), le gabarit web et repomix.
node_recent() {
  python3 -c 'import sys; sys.exit(tuple(int(x) for x in sys.argv[1].lstrip("v").split(".")[:2]) < (22, 12))' "$1" 2>/dev/null
}

sync_config() {
  # Les applications macOS n'héritent pas du PATH du shell : « npx » seul peut tomber sur un vieux Node.
  local mise_bin node_dir=""
  mise_bin="$(command -v mise || true)"
  if [ -z "$mise_bin" ] && [ -x "$HOME/.local/bin/mise" ]; then mise_bin="$HOME/.local/bin/mise"; fi
  if [ -z "$mise_bin" ] && has npx && has node && node_recent "$(node -v 2>/dev/null || true)"; then
    node_dir="$(dirname "$(command -v node)")"
  fi
  mkdir -p "$CLAUDE_DIR"
  backup "$CLAUDE_JSON"
  backup "$CLAUDE_DIR/settings.json"
  add_import || fail "import dans CLAUDE.md"
  link_skills || fail "liens des skills"
  python3 - "$CONFIG" "$CLAUDE_DIR/settings.json" "$CLAUDE_JSON" "$REPO/mcp/global.mcp.json" "$PURGE" "$REPO" "$mise_bin" "$node_dir" <<'PY' || fail "écriture de settings.json ou .claude.json"
import json, os, sys, tempfile

cfg_p, settings_p, cjson_p, mcp_p, purge, repo_dir, mise_bin, node_dir = sys.argv[1:9]


def load(p):
    return json.load(open(p, encoding="utf-8")) if os.path.exists(p) else {}


def save(p, data):
    # Temporaire dans le même dossier puis os.replace : jamais de fichier à moitié écrit.
    target = os.path.realpath(p)  # un lien symbolique reste un lien
    mode = os.stat(target).st_mode & 0o777 if os.path.exists(target) else 0o600
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(target), suffix=".tmp")
    try:
        with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as f:
            json.dump(data, f, indent=2, ensure_ascii=False)
            f.write("\n")
        os.chmod(tmp, mode)
        os.replace(tmp, target)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)


cfg = load(cfg_p)
s = load(settings_p)
mk = s.setdefault("extraKnownMarketplaces", {})
for name, repo in cfg["marketplaces"].items():
    if name in cfg.get("localMarketplaces", {}):
        path = os.path.normpath(os.path.join(repo_dir, cfg["localMarketplaces"][name]))
        mk[name] = {"source": {"source": "directory", "path": path}}
    else:
        mk.setdefault(name, {"source": {"source": "github", "repo": repo}})
ep = s.setdefault("enabledPlugins", {})
for p in cfg["enabledPlugins"]:
    ep.setdefault(p, True)
if purge == "1":
    for p in cfg["removePlugins"]:
        ep.pop(p, None)
    for suffix in cfg["removePluginSuffixes"]:
        for k in [k for k in ep if k.endswith(suffix)]:
            ep.pop(k)
    for m in cfg["removeMarketplaces"]:
        mk.pop(m, None)
save(settings_p, s)

j = load(cjson_p)
servers = j.setdefault("mcpServers", {})


def resilient(srv):
    if srv.get("command") != "npx":
        return srv
    if mise_bin:
        return {**srv, "command": mise_bin, "args": ["exec", "node@22", "--", "npx", *srv["args"]]}
    if node_dir:
        env = {**srv.get("env", {}), "PATH": node_dir + ":/usr/bin:/bin"}
        return {**srv, "command": os.path.join(node_dir, "npx"), "args": srv["args"], "env": env}
    return srv


for name, srv in load(mcp_p)["mcpServers"].items():
    cur = servers.get(name)
    # Absente, ou entrée telle que le socle l'écrivait avant : tout réglage personnel reste intact.
    if cur is None or (cur.get("command"), cur.get("args"), cur.get("env") or {}) == (srv["command"], srv["args"], {}):
        servers[name] = resilient(srv)
save(cjson_p, j)
PY
}

# statusLine de claude-hud et hooks d'Agent-Monitor, par les installateurs officiels des deux outils.
# claude-hud refuse de remplacer une statusLine existante : seul --replace-statusline l'y autorise.
setup_observability() {
  local hud
  hud="$(find "$CLAUDE_DIR/plugins/cache/claude-hud" -maxdepth 3 -name hud.mjs 2>/dev/null | sort -V | tail -1 || true)"
  if [ -z "$hud" ]; then
    echo "claude-hud pas téléchargé : voir l'étape plugins ci-dessus puis relancer --install."
  elif ! CLAUDE_CONFIG_DIR="$CLAUDE_DIR" node "$hud" install ${REPLACE_STATUSLINE:+--replace}; then
    echo "statusLine laissée en l'état (personnelle : --replace-statusline ; ou Node < 22.18, exigé par claude-hud)."
  fi
  if [ "$WITH_MONITOR" -eq 1 ]; then
    local dir="${AGENT_MONITOR_DIR:-$HOME/tools/Claude-Code-Agent-Monitor}"
    if [ -f "$dir/scripts/install-hooks.js" ]; then
      backup "$CLAUDE_DIR/settings.json"
      CLAUDE_CONFIG_DIR="$CLAUDE_DIR" node "$dir/scripts/install-hooks.js" --claude </dev/null ||
        fail "hooks Agent-Monitor"
    fi
  fi
}

# Node 22.12 : exigé par le gabarit web et repomix (claude-hud demande 22.18).
check_node() {
  has node || return 0 # absence déjà signalée
  local v hint="mise absent : --install, puis mise use -g node@22"
  v="$(node -v 2>/dev/null || true)"
  v="${v#v}"
  if has_mise; then hint="mise disponible : mise use -g node@22"; fi
  if node_recent "$v"; then
    ok "node $v (>= 22.12)"
  else
    ko "node $v < 22.12" "$hint"
  fi
}

doctor() {
  echo "== Outils requis"
  local t
  for t in git python3 uv node npm claude; do
    if has "$t"; then ok "$t"; else ko "$t" "à installer (--install ou gestionnaire de paquets)"; fi
  done
  check_node
  echo "== Outils du socle"
  for t in markitdown specify claude-monitor code-review-graph serena harlequin ccusage gemini repomix; do
    if has "$t"; then ok "$t"; else ko "$t" "bash scripts/bootstrap-host.sh --install"; fi
  done
  echo "== Confort (optionnel)"
  if has_mise; then ok "mise"; else opt "mise"; fi
  for t in tmux gh lazygit yazi gitleaks cs just delta ast-grep actionlint; do
    if has "$t"; then ok "$t"; else opt "$t"; fi
  done
  if [ "$(uname -s)" = Darwin ]; then
    if has brew && brew list --cask claude-devtools </dev/null >/dev/null 2>&1; then ok "claude-devtools"; else opt "claude-devtools"; fi
  fi
  echo "== Configuration ($CLAUDE_DIR)"
  if claude_md_ok; then ok "CLAUDE.md importe le socle"; else ko "CLAUDE.md" "--install"; fi
  if skills_ok; then ok "skills du dépôt présents"; else ko "skills" "--install"; fi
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
if "context7" not in load(cjson_p).get("mcpServers", {}):
    print("MCP context7 absent de ~/.claude.json")
PY
)"
  if [ -z "$missing" ]; then
    ok "plugins et MCP global conformes à config/core.json"
  else
    while IFS= read -r line; do ko "$line" "--install"; done <<<"$missing"
  fi
  local bar
  bar="$(python3 -c 'import json,sys
try:
    print((json.load(open(sys.argv[1], encoding="utf-8")).get("statusLine") or {}).get("command", ""))
except (OSError, ValueError, AttributeError):
    pass' "$CLAUDE_DIR/settings.json")"
  case "$bar" in
    *claude-hud*) ok "claude-hud actif" ;;
    "") opt "statusLine claude-hud" ;;
    *) ok "statusLine personnalisée conservée" ;;
  esac
  if grep -q 'hook-handler.js' "$CLAUDE_DIR/settings.json" 2>/dev/null; then ok "hooks Agent-Monitor"; else opt "hooks Agent-Monitor (--install --with-monitor)"; fi
  echo "== Plugins"
  if has claude; then
    local have plugin
    have="$(claude_cli plugin list --json </dev/null 2>/dev/null | list_ids id || true)"
    while IFS= read -r plugin; do
      if grep -qxF -- "$plugin" <<<"$have"; then ok "$plugin"; else ko "$plugin non installé" "--install"; fi
    done < <(cfg_list enabledPlugins)
  else
    ko "plugins" "CLI claude absente"
  fi
  echo "== Dépôt"
  # validate.py exige Python 3.11 (tomllib) et PyYAML : uv fournit les deux sans toucher au système.
  if uv run -q --no-project --python '>=3.11' --with pyyaml "$REPO/scripts/validate.py" >/dev/null 2>&1; then ok "validate.py"; else ko "validate.py" "uv run --no-project --python '>=3.11' --with pyyaml scripts/validate.py"; fi
  if has gitleaks; then
    if gitleaks dir "$REPO" >/dev/null 2>&1; then ok "gitleaks dir"; else ko "gitleaks dir" "fuite possible : gitleaks dir $REPO"; fi
    if gitleaks git "$REPO" >/dev/null 2>&1; then ok "gitleaks git (historique)"; else ko "gitleaks git" "fuite possible : gitleaks git $REPO"; fi
  else
    ko "gitleaks" "scan de secrets impossible : brew install gitleaks"
  fi
  if [ "${#FAILURES[@]}" -gt 0 ]; then
    echo "== Échecs pendant l'installation"
    local item
    for item in "${FAILURES[@]}"; do ko "$item" "corriger puis relancer --install"; done
  fi
  echo
  echo "Résultat : $OK OK, $KO ECHEC, $OPT optionnels absents"
  [ "$KO" -eq 0 ]
}

if [ "$MODE" = "install" ]; then
  install_tools
  sync_config
  install_plugins
  if [ "$WITH_MONITOR" -eq 1 ]; then install_monitor; fi
  setup_observability
  echo "== Auto-diagnostic final"
fi
doctor

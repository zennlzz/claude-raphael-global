#!/usr/bin/env bash
# Test de bootstrap-host.sh dans un faux HOME : uv, npm, brew, curl et claude sont des bouchons.
# Rien n'est installé et la configuration réelle n'est pas touchée.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
H="$T/home"
D="$H/.claude"
mkdir -p "$T/stub" "$D/skills/mon-skill" "$D/skills/debug-systematique" "$T/avec espace"

for c in uv npm brew; do printf '#!/bin/sh\nexit 0\n' >"$T/stub/$c"; done
# curl factice : écrit un faux binaire dans le fichier demandé par -o.
printf '#!/bin/sh\nwhile [ $# -gt 0 ]; do if [ "$1" = -o ]; then echo faux-mise >"$2"; fi; shift; done\n' >"$T/stub/curl"
# Bouchon claude : note chaque appel ; les motifs de CLAUDE_STUB_FAIL font échouer la commande.
cat >"$T/stub/claude" <<EOF
#!/bin/sh
echo "\$*" >>"$T/claude.log"
case "\$*" in
  "plugin list --json" | "plugin marketplace list --json") echo '[]' ;;
  *) if [ -n "\${CLAUDE_STUB_FAIL:-}" ]; then case "\$*" in *"\$CLAUDE_STUB_FAIL"*) exit 1 ;; esac; fi ;;
esac
EOF
chmod +x "$T"/stub/*

echo '# profil perso' >"$D/CLAUDE.md"
echo perso >"$D/skills/mon-skill/SKILL.md"
echo ancien >"$D/skills/debug-systematique/SKILL.md"
echo '{"enabledPlugins":{"ecc@ecc":true},"hooks":{"x":[]}}' >"$D/settings.json"
cp -R "$REPO/." "$T/avec espace/repo"
BOOT="$T/avec espace/repo/scripts/bootstrap-host.sh"

FAILED=0
check() {
  if eval "$2"; then echo "  PASS $1"; else
    echo "  FAIL $1"
    FAILED=1
  fi
}
# Le diagnostic final sort en 1 quand des outils manquent : seul le contenu compte ici.
run() { HOME="$H" PATH="$T/stub:$PATH" CLAUDE_HOME="$D" CLAUDE_JSON="$H/.claude.json" bash "$BOOT" "$@" >"$T/out.log" 2>&1 || true; }

run --install
run --install
check 'profil perso conservé' 'grep -q "profil perso" "$D/CLAUDE.md"'
check 'une seule ligne import' '[ "$(grep -c "^@" "$D/CLAUDE.md")" -eq 1 ]'
check 'skill perso conservé' '[ "$(cat "$D/skills/mon-skill/SKILL.md")" = perso ]'
check 'homonyme sauvegardé hors skills/' 'grep -qr ancien "$D/skills-backup"'
check 'plugin non retiré sans --purge' 'grep -q "ecc@ecc" "$D/settings.json"'
check 'hooks existants conservés' 'grep -q "\"hooks\"" "$D/settings.json"'
check 'context7 ajouté à .claude.json' 'grep -q context7 "$H/.claude.json"'
check 'aucun fichier temporaire laissé' '[ -z "$(find "$H" -name "*.tmp")" ]'
check 'marketplace locale ajoutée par son chemin' 'grep -q "plugin marketplace add .*avec espace/repo$" "$T/claude.log"'
check 'plugin du dépôt installé' 'grep -q "plugin install raphael-core@raphael-global" "$T/claude.log"'
check 'trois packs wshobson au plus' '[ "$(sort -u "$T/claude.log" | grep -c "plugin install .*@claude-code-workflows")" -le 3 ]'

: >"$T/claude.log"
CLAUDE_STUB_FAIL='plugin install claude-hud' run --install
check 'un plugin en échec ne bloque pas les suivants' 'grep -q "plugin install debugging-toolkit" "$T/claude.log"'
check 'échec listé au bilan' 'grep -q "ECHEC claude_cli plugin install claude-hud" "$T/out.log"'

printf '#!/bin/sh\nexit 1\n' >"$T/stub/brew"
echo '{}' >"$H/.claude.json"
run --install
check 'brew en échec : la configuration est faite quand même' 'grep -q context7 "$H/.claude.json"'
check 'brew en échec listé au bilan' 'grep -q "ECHEC brew install" "$T/out.log"'

printf '{ pas du json' >"$D/settings.json"
run --install
check 'JSON invalide : fichier laissé intact' '[ "$(cat "$D/settings.json")" = "{ pas du json" ]'
check 'JSON invalide : le diagnostic va au bout' 'grep -q "Résultat :" "$T/out.log"'

echo '{"enabledPlugins":{"ecc@ecc":true}}' >"$D/settings.json"
run --install --purge
check 'plugin retiré avec --purge' '! grep -q "ecc@ecc" "$D/settings.json"'

# CLI claude absente : PATH réduit aux bouchons (sans claude) et au système.
rm "$T/stub/claude"
HOME="$H" PATH="$T/stub:/usr/bin:/bin" CLAUDE_HOME="$D" CLAUDE_JSON="$H/.claude.json" bash "$BOOT" --install >"$T/out.log" 2>&1 || true
check 'CLI claude absente : avertissement, sans casser le reste' 'grep -q "CLI claude absente" "$T/out.log" && grep -q "Résultat :" "$T/out.log"'

# Les 6 CLI du socle : demandés à brew et npm, mise téléchargé puis vérifié par empreinte.
# PATH réduit : les outils déjà présents sur le poste ne doivent pas masquer le test.
for c in brew npm; do
  printf '#!/bin/sh\necho "%s $*" >>"%s/tools.log"\ncase "$1" in list) exit 1 ;; esac\n' "$c" "$T" >"$T/stub/$c"
done
printf '#!/bin/sh\nexit 0\n' >"$T/stub/uv"
chmod +x "$T"/stub/*
isolated() { HOME="$H" PATH="$T/stub:/usr/bin:/bin" CLAUDE_HOME="$D" CLAUDE_JSON="$H/.claude.json" bash "$BOOT" "$@" >"$T/out.log" 2>&1 || true; }

isolated --install
for t in just git-delta ast-grep actionlint; do
  check "$t demandé à brew" "grep -qx 'brew install $t' \"\$T/tools.log\""
done
check 'repomix demandé à npm, version figée' 'grep -q "npm install -g repomix@[0-9]" "$T/tools.log"'
check 'mise : empreinte fausse refusée' '[ ! -e "$H/.local/bin/mise" ] && grep -q "ECHEC mise .*SHA-256" "$T/out.log"'

# Même passage avec les empreintes du faux binaire, dans la copie du dépôt.
python3 - "$T/avec espace/repo/config/core.json" <<'PY'
import hashlib, json, sys

p = sys.argv[1]
cfg = json.load(open(p, encoding="utf-8"))
cfg["mise"]["sha256"] = {k: hashlib.sha256(b"faux-mise\n").hexdigest() for k in cfg["mise"]["sha256"]}
json.dump(cfg, open(p, "w", encoding="utf-8"))
PY
isolated --install
check 'mise : empreinte juste, binaire installé' '[ -x "$H/.local/bin/mise" ]'

printf '#!/bin/sh\necho v18.16.1\n' >"$T/stub/node"
chmod +x "$T/stub/node"
isolated --doctor
check 'doctor : Node < 22.12 signalé, mise proposé' 'grep -q "ECHEC node 18.16.1 < 22.12 -> mise disponible" "$T/out.log"'
printf '#!/bin/sh\necho v22.12.0\n' >"$T/stub/node"
isolated --doctor
check 'doctor : Node 22.12 accepté' 'grep -q "OK    node 22.12.0" "$T/out.log"'
rm "$H/.local/bin/mise"
printf '#!/bin/sh\necho v22.11.0\n' >"$T/stub/node"
isolated --doctor
if ! command -v mise >/dev/null 2>&1; then
  check 'doctor : sans mise, il le dit' 'grep -q "ECHEC node 22.11.0 < 22.12 -> mise absent" "$T/out.log"'
fi
for t in just delta ast-grep actionlint repomix; do
  check "doctor contrôle $t" "grep -qw -- '$t' \"\$T/out.log\""
done

# Barre personnelle, mise sur système inconnu, lancement de context7.
# curl note l'URL puis échoue ; node et npx sont factices ; hud.mjs est un leurre.
printf '#!/bin/sh\nfor a; do case "$a" in https*) echo "$a" >>"%s/curl.log" ;; esac; done\nexit 1\n' "$T" >"$T/stub/curl"
node_stub() { printf '#!/bin/sh\nif [ "$1" = -v ]; then echo %s; else echo "$*" >>"%s/node.log"; fi\n' "$1" "$T" >"$T/stub/node"; }
node_stub v22.18.0
printf '#!/bin/sh\nexit 0\n' >"$T/stub/npx"
chmod +x "$T"/stub/*
mkdir -p "$D/plugins/cache/claude-hud/claude-hud/0" "$H/.local/bin"
: >"$D/plugins/cache/claude-hud/claude-hud/0/hud.mjs"
bar() { printf '{"enabledPlugins":{"claude-hud@claude-hud":true},"statusLine":{"type":"command","command":"%s"}}' "$1" >"$D/settings.json"; }
c7() { python3 -c 'import json,sys; print(json.dumps(json.load(open(sys.argv[1]))["mcpServers"]["context7"]))' "$H/.claude.json"; }

bar 'bash /x/statusline.sh'
: >"$T/node.log"
isolated --install --purge
check '--purge conserve la barre personnelle' 'grep -q "bash /x/statusline.sh" "$D/settings.json"'
check 'sans --replace-statusline, pas de --replace' 'grep -q "hud.mjs install" "$T/node.log" && ! grep -q -- "--replace" "$T/node.log"'
check 'doctor : barre personnelle signalée comme telle' 'grep -q "OK    statusLine personnalisée conservée" "$T/out.log" && ! grep -q "claude-hud actif" "$T/out.log"'
: >"$T/node.log"
isolated --install --replace-statusline
check '--replace-statusline transmet --replace' 'grep -q "hud.mjs install --replace" "$T/node.log"'
bar "node /x/plugins/claude-hud/statusline.mjs"
isolated --doctor
check 'doctor : claude-hud actif reconnu' 'grep -q "OK    claude-hud actif" "$T/out.log"'
echo '{"enabledPlugins":{"claude-hud@claude-hud":true}}' >"$D/settings.json"
isolated --doctor
check 'doctor : plugin activé sans barre, pas de faux OK' '! grep -qE "claude-hud actif|personnalisée" "$T/out.log"'

uname_stub() { printf '#!/bin/sh\nif [ "$1" = -m ]; then echo %s; else echo %s; fi\n' "$2" "$1" >"$T/stub/uname"; chmod +x "$T/stub/uname"; }
for p in Linux/armv7l Linux/arm64 FreeBSD/amd64; do
  rm -f "$H/.local/bin/mise" "$T/curl.log"
  uname_stub "${p%/*}" "${p#*/}"
  isolated --install
  check "mise : $p refusé sans téléchargement" "grep -q 'non pris en charge ($p)' \"\$T/out.log\" && [ ! -e \"\$T/curl.log\" ]"
done
for p in Darwin/arm64:macos-arm64 Darwin/x86_64:macos-x64 Linux/x86_64:linux-x64 Linux/aarch64:linux-arm64; do
  rm -f "$T/curl.log"
  s="${p%%/*}" m="${p#*/}"
  uname_stub "$s" "${m%:*}"
  isolated --install
  check "mise : ${p%:*} demande ${p#*:}" "grep -q -- '-${p#*:}\$' \"\$T/curl.log\""
done
rm "$T/stub/uname"

echo '{}' >"$H/.claude.json"
isolated --install
check 'context7 sans mise : npx absolu avec son PATH' 'c7 | grep -qF "\"command\": \"$T/stub/npx\"" && c7 | grep -qF "\"PATH\": \"$T/stub:"'
node_stub v18.16.1
echo '{}' >"$H/.claude.json"
isolated --install
check 'context7 avec vieux Node : entrée portable' 'c7 | grep -qF "\"command\": \"npx\""'
printf '#!/bin/sh\nexit 0\n' >"$H/.local/bin/mise"
chmod +x "$H/.local/bin/mise"
isolated --install
check 'context7 : entrée nue existante relancée par mise' 'c7 | grep -qF "\"command\": \"$H/.local/bin/mise\"" && c7 | grep -qF "\"node@22\""'
echo '{"mcpServers":{"context7":{"command":"perso","args":[]}}}' >"$H/.claude.json"
isolated --install
check 'context7 personnel intact' 'c7 | grep -qF "\"command\": \"perso\""'

if [ "$FAILED" -ne 0 ]; then
  tail -30 "$T/out.log"
  exit 1
fi
echo 'test-bootstrap : OK'

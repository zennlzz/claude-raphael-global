#!/bin/bash
# Session cloud : éteint les plugins claude.ai listés dans config/core.json (disableSyncedPlugins).
# Appelé par le script de démarrage des environnements cloud. Rien n'est supprimé du compte :
# pour rallumer un plugin, retirer son nom de la liste. Une panne réseau ne modifie rien et ne bloque pas la session.
set -uo pipefail
src="${PLUGINS_SOURCE:-https://raw.githubusercontent.com/zennlzz/claude-raphael-global/main}"
liste=$(mktemp)
trap 'rm -f "$liste"' EXIT
curl -fsSL --retry 3 --max-time 20 -o "$liste" "$src/config/core.json" || { echo "[plugins] liste non récupérée, rien n'est modifié"; exit 0; }
python3 - "$liste" <<'PY' || echo "[plugins] échec, tous les plugins restent allumés"
import json, sys
from pathlib import Path

noms = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))["disableSyncedPlugins"]
fichier = Path.home() / ".claude" / "settings.json"
fichier.parent.mkdir(exist_ok=True)
reglages = json.loads(fichier.read_text(encoding="utf-8")) if fichier.exists() else {}
plugins = reglages.setdefault("enabledPlugins", {})
for nom in noms:
    plugins.setdefault(f"{nom}@synced", False)
fichier.write_text(json.dumps(reglages, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
print(f"[plugins] {len(noms)} plugins éteints")
PY
exit 0

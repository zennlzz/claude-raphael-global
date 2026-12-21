# claude-raphael-global

Socle global d'ingénierie pour Claude Code, valable pour tout type de projet : web et fullstack, API, data et ML, CLI, automatisation, script ponctuel. Aucune règle métier ici : elles vivent dans le `.claude/` de chaque projet.

Architecture détaillée, diagrammes et protocole de relais : [ARCHITECTURE.md](ARCHITECTURE.md).

## Démarrage

Sur le poste hôte, dans l'ordre :

| Système | Diagnostic (lecture seule) | Installation |
|---|---|---|
| macOS / Linux | `bash scripts/bootstrap-host.sh --doctor` | `bash scripts/bootstrap-host.sh --install` |
| Windows (PowerShell 7) | `pwsh scripts/bootstrap-host.ps1 -Doctor` | `pwsh scripts/bootstrap-host.ps1 -Install` |

L'installation sauvegarde `~/.claude/CLAUDE.md`, `~/.claude.json` et `~/.claude/settings.json` en `.bak` horodaté, installe les outils manquants, relie `CLAUDE.md` et `skills/`, fusionne `context7` dans `~/.claude.json`, puis relance le diagnostic. Fermer Claude Code avant.

## Créer un projet

    ./scripts/init-project.sh mon-projet python-app
    .\scripts\init-project.ps1 -Nom mon-projet -Archetype web-fullstack

| Archétype | Pour | Preset MCP |
|---|---|---|
| `python-app` | API, backend, CLI, scripts, automatisations | `project-base` |
| `web-fullstack` | Frontend, SPA, application web | `project-web` |
| `data-ml` | Data, analytics, prévision, tableaux de bord | `project-data` |
| `blank` | Autre langage, infra, polyglotte | `project-base` |

## Cockpit

`./scripts/cockpit.sh /chemin/projet` (tmux) ou `.\scripts\cockpit.ps1 -Projet C:\chemin\projet` (Windows Terminal). Onglet 1 : Claude Code et HUD, `claude-monitor`, Agent-Monitor. Onglet 2 : `lazygit` et `yazi` (`--sql` / `-Sql` pour `harlequin`).

## Contenu

- `CLAUDE.md` : règles globales, moins de 90 lignes.
- `skills/` : 8 skills (`spec-avant-code`, `orchestration-agents`, `handoff-inter-ia`, `debug-systematique`, `test-ui-playwright`, `qualite-et-securite`, `os-ingenierie`, `prompt-master`).
- `mcp/` : presets par projet. Seul `context7` est global.
- `templates/` : 4 archétypes et la base commune.
- `config/core.json` : source unique des plugins, marketplaces et outils, lue par les deux scripts `bootstrap-host`.
- `plugins/raphael-core/` : 15 sous-agents répartis par modèle, 3 skills web, hook `▶ agent → modèle`.
- `scripts/cloud-plugins.sh` : éteint dans les sessions cloud les plugins listés dans `config/core.json` (`disableSyncedPlugins`).
- `scripts/validate.py` : validations exécutées dans le conteneur et par la CI.

## Étendre pour un projet

Ajouter dans le projet `AGENTS.md` (règles métier) et `.claude/skills/` (savoir-faire spécifique). Ne rien ajouter de métier dans ce dépôt.

## Limites connues

- Les 4 scripts PowerShell ne sont validés que par la CI Windows (aucun `pwsh` dans le conteneur de développement).
- Les versions des `package.json` et `pyproject.toml` des templates n'ont pas été résolues par un vrai `install`.

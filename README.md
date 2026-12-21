# claude-raphael-global

Socle global d'ingénierie pour Claude Code, valable pour tout type de projet : web et fullstack, API, data et ML, CLI, automatisation, script ponctuel. Aucune règle métier ici : elles vivent dans le `.claude/` de chaque projet.

Architecture détaillée, diagrammes et protocole de relais : [ARCHITECTURE.md](ARCHITECTURE.md).

## Démarrage

Sur le poste hôte, dans l'ordre :

| Système | Diagnostic (lecture seule) | Installation |
|---|---|---|
| macOS / Linux | `bash scripts/bootstrap-host.sh --doctor` | `bash scripts/bootstrap-host.sh --install` |

L'installation sauvegarde `~/.claude/CLAUDE.md`, `~/.claude.json` et `~/.claude/settings.json` en `.bak` horodaté, installe les outils manquants, ajoute à ton `CLAUDE.md` une ligne qui importe celui du socle, ajoute les skills du dépôt à côté des tiens, fusionne `context7` dans `~/.claude.json`, puis relance le diagnostic. Elle ne retire rien : `--purge` désactive en plus les plugins listés dans `config/core.json` (à relire avant, la liste est large). Ta `statusLine` n'est jamais touchée, même avec `--purge` : seul `--replace-statusline` la remplace par `claude-hud`. Pour `context7`, l'entrée passe par `mise` s'il est présent, sinon par le `npx` d'un Node 22.12 ou plus : une application macOS ne lit pas le `PATH` du terminal. Fermer Claude Code avant.

## Créer un projet

    ./scripts/init-project.sh mon-projet python-app

| Archétype | Pour | Preset MCP |
|---|---|---|
| `python-app` | API, backend, CLI, scripts, automatisations | `project-base` |
| `web-fullstack` | Frontend, SPA, application web | `project-web` |
| `data-ml` | Data, analytics, prévision, tableaux de bord | `project-data` |
| `blank` | Autre langage, infra, polyglotte | `project-base` |

Serveur Excel en option (`mcp/project-excel.mcp.json`) : ajouter `--excel` après l'archétype. `data-ml` garde un socle léger, avec les extras `viz`, `forecast` et `docs`.

Plugins du socle (`config/core.json`), installés ou mis à jour par `bootstrap-host.sh --install` via la CLI `claude plugin` : `raphael-core` (marketplace locale : ce dépôt), `document-skills`, `claude-hud`, `planning-with-files`, et trois packs de `wshobson/agents` (le maximum) : `comprehensive-review`, `security-scanning`, `debugging-toolkit`. Un plugin désactivé à la main le reste.

Versions figées dans `config/core.json` et `mcp/` : les mettre à jour volontairement. Les marketplaces, les formules Homebrew et le serveur GitHub distant ne sont pas figés.

Avec `--install`, `claude-hud` pose sa `statusLine` seulement s'il n'y en a aucune (ou avec `--replace-statusline`), et `--with-monitor` ajoute les hooks d'Agent-Monitor (les autres hooks sont conservés).

## Outils en ligne de commande

Installés par `--install`, contrôlés par `--doctor`. Ce sont des commandes : aucun contexte consommé tant qu'on ne les appelle pas.

| Outil | Rôle |
|---|---|
| `mise` | Versions de Node par projet (`mise.toml` du gabarit web). Binaire officiel, empreinte vérifiée |
| `just` | Mêmes recettes dans les gabarits : `just check`, `just lint`, `just test` |
| `delta` (`git-delta`) | Diffs lisibles, côte à côte dans `lazygit` |
| `ast-grep` | Recherche et réécriture de code par structure plutôt que par texte |
| `actionlint` | Vérifie les workflows GitHub Actions (aussi en CI) |
| `repomix` | Met une sélection de fichiers en un seul pack pour un autre assistant (skill `handoff-inter-ia`) |

`delta` dans `lazygit` (0.67 ou plus) : le fichier `config.yml` est dans le dossier donné par `lazygit --print-config-dir`. L'installation ne le modifie pas.

```yaml
git:
  diffRenderers:
    - command: delta --paging=never --side-by-side
```

## Cockpit

`./scripts/cockpit.sh /chemin/projet` (tmux). Onglet 1 : Claude Code et HUD, `claude-monitor`, Agent-Monitor. Onglet 2 : `lazygit` et `yazi` (`--sql` pour `harlequin`).

## Contenu

- `CLAUDE.md` : règles globales, moins de 90 lignes.
- `skills/` : 8 skills (`spec-avant-code`, `orchestration-agents`, `handoff-inter-ia`, `debug-systematique`, `test-ui-playwright`, `qualite-et-securite`, `os-ingenierie`, `prompt-master`).
- `mcp/` : presets par projet. Seul `context7` est global.
- `templates/` : 4 archétypes et la base commune.
- `config/core.json` : source unique des plugins, marketplaces et outils, lue par les deux scripts `bootstrap-host`.
- `plugins/raphael-core/` : 15 sous-agents répartis par modèle, 3 skills web, hook `▶ agent → modèle`, garde-fou `Bash` (`hooks/guard_bash.py`) : refuse `rm -rf` sur `/` ou `~` ; demande confirmation pour `git push` forcé, `git reset --hard` et tout accès à un `.env` autre que `.env.example`. Aucun contexte consommé. C'est un filet contre les accidents, pas une barrière : un script ou une variable le contourne, et l'outil `Read` n'est pas couvert.
- `scripts/cloud-plugins.sh` : éteint dans les sessions cloud les plugins listés dans `config/core.json` (`disableSyncedPlugins`).
- `scripts/validate.py` : validations exécutées dans le conteneur et par la CI.

## Étendre pour un projet

Ajouter dans le projet `AGENTS.md` (règles métier) et `.claude/skills/` (savoir-faire spécifique). Ne rien ajouter de métier dans ce dépôt.

## Limites connues

- Le gabarit `web-fullstack` exige Node 22.12 ou plus.
- Les scripts Windows (`*.ps1`) ne sont plus entretenus et ne doivent pas être lancés : `bootstrap-host.ps1 -Install` remplace `CLAUDE.md` et retire des plugins sans demander. La CI n'en analyse que la syntaxe.
- Le cockpit lance Agent-Monitor avec `CCAM_NO_AUTO_HOOKS=1` : sans `--with-monitor`, le tableau de bord reste vide. Il le cherche dans `AGENT_MONITOR_DIR`, puis `~/tools/`.
- `ccusage` n'a plus de mode `--live` : le repli rafraîchit `blocks --active` toutes les 30 s.

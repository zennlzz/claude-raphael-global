# claude-raphael-global

Cockpit global Claude Code : orchestration multi-agents, observabilité temps réel, skills métier et templates Python (`uv`).

## Architecture du cockpit
- **Terminal & Multi-modèles** : `claude-code` + `codex-plugin-cc` (`/codex:review`, `/codex:adversarial-review`, `/codex:rescue`) + `claude-code-devcontainer`.
- **Observabilité multi-agents & tokens** :
  - `claude-hud` : barre inline sous le prompt (modèle, contexte `%`, outils, subagents, todos).
  - `Claude-Code-Agent-Monitor` (`ccam`) : dashboard temps réel (`http://localhost:5173`) des subagents, statuts, tokens et coûts.
  - `Claude-Code-Usage-Monitor` (`claude-monitor`) : burn-rate et alerte fenêtre 5 h en terminal.
  - `claude-devtools` : inspection visuelle des traces, arbres de subagents et compactions.
  - `ccusage` : bilans quotidiens/mensuels en CLI.
- **Orchestration & Intelligence de code** : `wshobson/agents`, `planning-with-files`, `spec-kit`, `code-review-graph`, `context7`, `markitdown`, `agentmemory`.
- **Escouades Python (`uv`)** : `data-excel`, `forecast`, `app-streamlit`.

## Commandes rapides
- **Lancer le cockpit 3 panneaux** :
  - Windows : `.\scripts\cockpit.ps1 -Projet C:\chemin\vers\projet`
  - Linux / macOS : `./scripts/cockpit.sh /chemin/vers/projet`
- **Créer un nouveau projet** :
  - Windows : `.\scripts\init-project.ps1 -Nom mon-projet -Escouade data-excel`
  - Linux / macOS : `./scripts/init-project.sh mon-projet data-excel`

## Extension Cockpit Pro

Outils ajoutés (aucun n'est chargé en global : les MCP vont dans le `.mcp.json` du projet) :

| Outil | Rôle | Installation |
|---|---|---|
| `claude-squad` (`cs`) | Sessions Claude Code / Codex en parallèle dans des `git worktree` isolés. Exige `tmux` et `gh`. Licence AGPL-3.0 | `brew install claude-squad`, puis lien `cs` (fait par `tools.sh`) |
| `gemini-cli` (`gemini`) | 3e modèle CLI. Plus d'offre gratuite individuelle d'après son README (Code Assist payant ou clé API). Il envoie tes prompts à Google : à éviter sur des données métier sans accord | `npm install -g @google/gemini-cli` |
| `serena` | MCP de navigation par symboles (LSP). Licence GPL-3.0 sauf le composant SolidLSP (MIT) | `uv tool install -p 3.13 serena-agent` |
| `playwright-mcp` | Navigateur piloté (Streamlit, `suivi_omni`). Node 20+ | via `mcp/project-web-ui.mcp.json` |
| `lazygit`, `yazi`, `zellij` | Diffs et commits, explorateur de fichiers, alternative à tmux | `brew install lazygit yazi zellij` |
| `harlequin` | IDE SQL pour DuckDB, Parquet, CSV | `uv tool install harlequin` |
| `fastexcel`, `xlsxwriter`, `great-tables` | Lecture Excel rapide avec Polars, génération de classeurs, tableaux KPI | dans les `pyproject.toml` des templates |
| `pyright`, `pre-commit` | Typage strict, hooks Git | groupe `dev` des templates |
| `gitleaks` | Bloque les fuites de secrets avant commit | `brew install gitleaks`, hook dans `templates/common/.pre-commit-config.yaml` |

**Presets MCP par escouade** (copiés par `init-project`) : `data-excel` → `project-excel`, `app-streamlit` → `project-web-ui`, `forecast` → `project-pro-code`.

**Cockpit à 2 onglets** (`scripts/cockpit.sh`, `scripts/cockpit.ps1`) : le 1er (`claude` + `claude-monitor` + Agent-Monitor) ne change pas ; le 2e, « Git & SQL », ouvre `lazygit` à gauche et `harlequin` à droite. `yazi` se lance dans n'importe quel shell.

**Optionnel :** `obra/superpowers` peut s'installer comme plugin pour les projets en TDD strict ; il n'est pas activé par défaut.

**Écarts avec la spec d'origine, vérifiés dans les docs :** serena se lance avec `serena start-mcp-server --context claude-code --project-from-cwd` (pas `uvx --from git+…` ni `--context ide-assistant`, absents de la doc actuelle) ; `harlequin` s'installe sans extra `[duckdb]` (DuckDB est inclus) ; le serveur GitHub utilisé est le serveur officiel distant.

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

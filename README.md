# claude-raphael-global

Config Claude Code personnelle : un noyau léger actif partout, des escouades activées par projet.

## Installer (Mac, Terminal)

    git clone https://github.com/zennlzz/claude-raphael-global.git ~/claude-raphael-global
    bash ~/claude-raphael-global/install.sh    # noyau : plugins, règles (sauvegarde settings.json.bak)
    bash ~/claude-raphael-global/tools.sh      # markitdown, spec-kit, code-review-graph (prérequis : brew install uv)
    bash ~/claude-raphael-global/check.sh      # test, lecture seule

Puis redémarrer Claude Code et taper `/claude-hud:setup`. Relançable sans doublons. `install.sh` retire aussi les plugins des anciennes versions (méga-packs, doublons de monitoring).

## Noyau (actif sur tous les projets)

| Rôle | Dépôt |
|---|---|
| Moteur | anthropics/claude-code |
| Cerveau perso | zennlzz/claude-raphael-global (plugin `raphael-core` : 22 sous-agents par modèle, 3 skills, hook `▶ agent → modèle`) |
| Skills officiels | anthropics/skills (`document-skills`) |
| Cadrage | github/spec-kit (`specify init --here --force --integration claude`, par projet) |
| Doc à jour | upstash/context7 |
| Git et PR | github/github-mcp-server (`.mcp.json` du projet, jamais global) |
| Revue de code | tirth8205/code-review-graph (par projet : `code-review-graph install --platform claude-code`, puis `build`) |
| Ingestion de documents | microsoft/markitdown |
| Cockpit | jarrodwatts/claude-hud (direct) + ccusage/ccusage (`npx ccusage daily --breakdown`, par modèle) |
| Python | astral-sh/uv |

Jokers, à la demande : `openai/codex-plugin-cc` (`/plugin install codex@openai-codex`, contre-audit ; nécessite la Codex CLI). `trailofbits/claude-code-devcontainer` est archivé par ses auteurs, qui recommandent `trailofbits/coop`, non vérifié.

## Escouades (par projet)

    bash new-project.sh data-excel ~/projets/stock          # polars, duckdb, pydantic, pandera, xlwings, marimo + MCP excel
    bash new-project.sh forecast ~/projets/reassort         # statsforecast, mlforecast (neuralforecast : uv sync --extra deep)
    bash new-project.sh app-streamlit ~/projets/cockpit     # streamlit, aggrid, echarts (shadcn-ui : uv sync --extra ui)
    ajouter --github pour le MCP GitHub (variable GITHUB_PAT à définir)

Chaque commande crée le `pyproject.toml` de l'escouade, le `.mcp.json` utile et lance `uv sync`. Les `pyproject.toml` sont syntaxiquement valides mais les dépendances n'ont jamais été résolues.

## Hors noyau

Référence seulement : voir `repos.txt`, section `# référence`. Retirés : Claude-Code-Usage-Monitor, token-monitor, Claude-Code-Agent-Monitor, ECC, wshobson/agents, claude-code-templates, claude-skills, gentle-ai, ponytail, prophet, darts, openai/codex seul.

## Limites connues

- `boite-a-outils-raphael` (ton dépôt perso) reste activé : les agents Excel en dépendent peut-être, non vérifié.
- Le MCP GitHub utilise `${GITHUB_PAT}` dans `.mcp.json` : l'expansion de variable n'a pas été vérifiée dans la doc.
- Un PAT GitHub a des droits larges : limite les toolsets, ne commite jamais le jeton.
- Benchmarks de code-review-graph : mesurés par l'auteur, pas indépendants.

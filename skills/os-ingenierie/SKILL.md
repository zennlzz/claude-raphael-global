---
name: os-ingenierie
description: Faire évoluer, auditer ou étendre le dépôt socle claude-raphael-global (CLAUDE.md global, skills, presets MCP, templates, scripts, CI) sans le coupler à un métier. À utiliser pour toute modification de ce dépôt ou de la config globale ~/.claude.
---

# Socle d'ingénierie universel

Ce dépôt est un socle polyvalent. Il porte tout type de projet (web, API, data et ML, CLI, automatisation, script) sans connaître aucun métier ni aucune entreprise. Détails : `ARCHITECTURE.md`.

## Les 4 risques à éliminer
1. **Contexte obèse** : noyau global minimal, skills chargés à la demande, MCP spécialisés dans le `.mcp.json` du projet. Seul `context7` est global.
2. **Confiance aveugle** : aucune livraison sans preuve déterministe.
3. **Boîte noire multi-agents** : cockpit à 4 niveaux d'observation (HUD, Agent-Monitor, claude-monitor, devtools et ccusage).
4. **Confusion d'environnements** : séparer le Conteneur, la CI GitHub et le Poste hôte. Ne jamais simuler une validation impossible.

## Règles pour modifier ce dépôt
- **Aucun couplage métier** : une règle propre à un domaine va dans le `.claude/CLAUDE.md` ou `.claude/skills/` du projet concerné. `scripts/validate.py` échoue si un terme métier réapparaît.
- **Politique d'outils** : la liste des assistants et plugins autorisés est dans `config/core.json` et `CLAUDE.md`. `scripts/validate.py` fait respecter les exclusions.
- **Source unique** : plugins, marketplaces et outils se déclarent dans `config/core.json`, lu par les deux scripts `bootstrap-host`. Ne rien dupliquer dans les scripts.
- **Proportionnalité** : `CLAUDE.md` reste sous 90 lignes. Ajouter un skill plutôt qu'une règle globale.
- **Un skill = un déclencheur net**, sans chevauchement avec les autres (relire les descriptions avant d'en ajouter).

## Workflow d'évolution
1. Auditer l'existant (`python3 scripts/validate.py`, `git status`).
2. Cadrer la modification (skill `spec-avant-code`).
3. Modifier, puis rejouer `validate.py` et `bash -n scripts/*.sh`.
4. Répartir honnêtement les preuves : **Conteneur** (JSON, TOML, YAML, shell, frontmatter, cohérence des chemins), **CI** (`gitleaks` historique complet, `shellcheck`, PowerShell sous Windows), **Poste hôte** (`bootstrap-host --doctor`).
5. Rapport : arbitrages, matrice de vérification, `git status`. Attendre la validation avant tout commit ou push.

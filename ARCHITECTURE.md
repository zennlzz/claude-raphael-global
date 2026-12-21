# Architecture du socle

Ce dépôt est un socle d'ingénierie universel pour Claude Code. Il ne connaît aucun métier : les règles propres à un domaine vivent dans le `.claude/` de chaque projet.

## 1. Topologie en 5 couches

```text
┌────────────────────────────────────────────────────────────────────────┐
│ Couche 5  Plans d'exécution   Conteneur  |  CI GitHub  |  Poste hôte   │
├────────────────────────────────────────────────────────────────────────┤
│ Couche 4  Cockpit             HUD · Agent-Monitor · claude-monitor ·   │
│                               devtools + ccusage · lazygit · yazi      │
├────────────────────────────────────────────────────────────────────────┤
│ Couche 3  Archétypes & MCP    python-app · web-fullstack · data-ml ·   │
│                               blank   +   mcp/project-{base,web,data}  │
├────────────────────────────────────────────────────────────────────────┤
│ Couche 2  Skills (7)          chargés à la demande                     │
├────────────────────────────────────────────────────────────────────────┤
│ Couche 1  Noyau global        CLAUDE.md (< 90 lignes) + context7       │
└────────────────────────────────────────────────────────────────────────┘
        Projet : .claude/CLAUDE.md + .claude/skills/ + .mcp.json (règles métier ici)
```

| Couche | Contenu | Pourquoi |
|---|---|---|
| 1 | `CLAUDE.md`, MCP `context7`, plugins du noyau (`config/core.json`) | Contexte minimal : divulgation progressive |
| 2 | `skills/` : `spec-avant-code`, `orchestration-agents`, `handoff-inter-ia`, `debug-systematique`, `test-ui-playwright`, `qualite-et-securite`, `os-ingenierie`, `prompt-master` | Savoir-faire chargé seulement quand il sert |
| 3 | `templates/`, `mcp/` | Un projet démarre avec le bon outillage et les seuls MCP utiles |
| 4 | `scripts/cockpit.*` | Voir en direct qui tourne, avec quel modèle, à quel coût |
| 5 | `scripts/validate.py`, `.github/workflows/ci.yml`, `scripts/bootstrap-host.*` | Chaque preuve est prise en charge par le bon environnement |

## 2. Flux de travail

```mermaid
flowchart TD
    A[Demande] --> B{Triviale ?}
    B -- oui --> E[Implémenter et prouver]
    B -- non --> C[spec-avant-code : spec courte]
    C --> D{Validée ?}
    D -- non --> C
    D -- oui --> F{Lots indépendants ?}
    F -- oui --> G[orchestration-agents : lots disjoints]
    F -- non --> E
    G --> E
    E --> H[qualite-et-securite : lint, types, tests, secrets, diff]
    H --> I{Preuves vertes ?}
    I -- non --> J[debug-systematique]
    J --> E
    I -- oui --> K[Rapport honnête : vérifié, non vérifié, non fait]
```

## 3. Symbiose entre assistants et barrière d'anonymisation

Chaque assistant est autonome seul. Le relais sert à croiser les avis.

```mermaid
sequenceDiagram
    participant U as Utilisateur
    participant C as Claude Code (local)
    participant G as Gemini
    participant X as ChatGPT gratuit (web)
    U->>C: Demande
    C->>C: Cadre, implémente, teste
    C->>G: Relais 5 blocs (T0 ou T1 ; T2 seulement en espace privé)
    G-->>C: Avis amont ou audit indépendant
    C->>C: Vérifie par preuve déterministe
    Note over C,X: Barrière d'anonymisation
    C->>C: Extrait minimal, données synthétiques, zéro secret
    C->>U: Extrait anonymisé à coller (manuel)
    U->>X: Question de contre-avis
    X-->>U: Réponse
    U->>C: Réponse collée
    C->>C: Traite comme hypothèse, vérifie, contredit si faux
    C->>U: Rapport
```

### Classification des données
| Niveau | Contenu | Claude Code (local) | Gemini | ChatGPT gratuit | GitHub |
|---|---|:---:|:---:|:---:|:---:|
| T0 public ou générique | code ouvert, algorithme abstrait, regex, gabarit | oui | oui | oui | oui |
| T1 interne technique | architecture, schémas abstraits, spec sans donnée sensible | oui | oui | si généralisé | selon la visibilité |
| T2 sensible | secrets, clés, données personnelles, fichiers pro bruts | local seulement | espace privé payant seulement | **interdit** | **interdit** |

Gemini CLI n'a plus d'offre gratuite individuelle d'après son README (compte Code Assist payant ou clé API) et envoie les prompts à Google : T2 uniquement dans un cadre privé contractuel.

### Protocole de relais (5 blocs)
1. Objectif. 2. État vérifié (preuve, pas impression). 3. Décisions et invariants. 4. Angles morts et risques. 5. Prochaine action et niveau T0, T1 ou T2. Détail dans `skills/handoff-inter-ia/SKILL.md`.

## 4. Les trois plans d'exécution

| Contrôle | Plan A : Conteneur Linux | Plan B : CI GitHub | Plan C : Poste hôte |
|---|---|---|---|
| JSON, TOML, YAML | `scripts/validate.py` | `validate.py` | `validate.py` via `--doctor` |
| `bash -n` | oui | oui | oui |
| `shellcheck` | si présent | oui (`ubuntu-latest`) | non |
| Frontmatter des skills, chemins, politiques | `validate.py` | `validate.py` | `validate.py` |
| `gitleaks` historique complet | non (outil absent) | oui, `fetch-depth: 0` | `--doctor` |
| Analyse PowerShell (AST, PSScriptAnalyzer) | non (`pwsh` absent) | oui (`windows-latest`) | n/a |
| Installation des outils, liens `~/.claude` | non | non | `bootstrap-host --install` |
| Test navigateur réel | non | non | oui, skill `test-ui-playwright` |

Règle : on ne simule jamais une validation impossible dans l'environnement courant. On la déclare et on nomme le plan qui la prend en charge.

## 5. Table de routage universelle

| Situation | Outil |
|---|---|
| Modification non triviale | skill `spec-avant-code` |
| Lots indépendants | skill `orchestration-agents`, subagents en périmètres disjoints |
| Bug | skill `debug-systematique` |
| Interface web | skill `test-ui-playwright` (preset `project-web`) |
| Avant commit ou PR | skill `qualite-et-securite` |
| Avis d'un autre assistant | skill `handoff-inter-ia` |
| API récente ou mal connue | MCP `context7` |
| Navigation par symboles, renommage sûr | MCP `serena` (presets de projet) |
| Rayon d'impact d'un changement | `code-review-graph` |
| Conversion de documents en Markdown | `markitdown` |
| Cadrage d'un gros projet | `spec-kit` ou `planning-with-files`, jamais les deux |
| Évolution de ce dépôt | skill `os-ingenierie` |
| Version de Node par projet | `mise` |
| Lancer les contrôles d'un projet | `just check` |
| Chercher ou réécrire du code par structure | `ast-grep` |
| Workflow GitHub Actions modifié | `actionlint` |
| Pack de fichiers pour un autre assistant | `repomix` (filtres stricts) |
| Relire un diff côte à côte | `lazygit` avec `delta` (voir README) |

Modèle des subagents : opus pour la conception, sonnet pour la production, haiku pour la lecture seule (déclaré dans l'en-tête de chaque agent du plugin `raphael-core`).

## 6. Observabilité à 4 niveaux
1. **Inline** : `claude-hud` (modèle, branche, contexte en %, outil actif, subagents, todos).
2. **Subagents en direct** : `Claude-Code-Agent-Monitor` (serveur `:4820`, tableau de bord `:5173`).
3. **Quota en direct** : `claude-monitor` (burn-rate, fenêtre de 5 h).
4. **Après coup** : `claude-devtools` (arbre des subagents, compactions) et `ccusage` (`daily --breakdown` pour le détail par modèle).

À la demande : `claude-squad` (sessions parallèles dans des `git worktree`), `claude-code-devcontainer` (archivé par ses auteurs, qui recommandent `trailofbits/coop`, non vérifié), `agentmemory` (mémoire inter-sessions sur projets longs).

## 7. Étendre pour un projet
Ajouter dans le projet, jamais ici : `.claude/CLAUDE.md` (règles de domaine, vocabulaire, invariants) et `.claude/skills/<nom>/SKILL.md`. Le socle fournit la méthode, le projet fournit le sens.

## 8. Arbitrages
- `config/core.json` est la source unique des plugins, marketplaces et outils : `bootstrap-host.sh` le lit, aucune liste n'est dupliquée.
- Les noms de projet sont validés par motif et les jetons remplacés sans `sed`, pour qu'un nom ne puisse injecter de motif.
- `cockpit.sh` ne détruit jamais une session tmux existante (`--reset` pour la recréer).
- Le serveur Excel est isolé dans le preset optionnel `project-excel` (`--excel`), restreint au dossier du projet (`--allow-dir`).
- Le serveur GitHub utilisé est le serveur officiel distant ; le paquet npm historique est archivé.
- `init-project` n'exécute pas `code-review-graph install` : cette commande écrit hooks et MCP et se lance à la main, projet par projet.
- `bootstrap-host` n'écrase rien de personnel : `CLAUDE.md` importe le socle par une ligne `@chemin`, les skills s'ajoutent un par un, les retraits de plugins exigent `--purge`, et remplacer la `statusLine` exige `--replace-statusline`.
- Les scripts `*.ps1` ne sont plus entretenus : le socle vise macOS et Linux.
- Les outils en plus sont des CLI, pas des serveurs MCP : zéro token de contexte permanent.
- `mise` vient de sa version officielle figée (empreinte SHA-256) : la formule Homebrew compilerait Rust et LLVM sur un préfixe non standard.
- La CI crée un projet par archétype et lance ses contrôles : une analyse syntaxique ne suffit pas à prouver un gabarit.

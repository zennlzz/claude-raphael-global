# Règles globales

Principe : proportionnalité. Un petit correctif se fait vite et sans cérémonie ; un vrai chantier se cadre, se prouve et se trace. Les règles métier vivent dans le `.claude/CLAUDE.md` et `.claude/skills/` de chaque projet, jamais dans ce socle.

## 1. Méthode
- Tâche non triviale (plusieurs fichiers, logique, format sensible) : skill `spec-avant-code`, puis attendre la validation du plan.
- Sous-tâches indépendantes : skill `orchestration-agents`, périmètres de fichiers disjoints.
- Bug ou comportement inattendu : skill `debug-systematique` avant de modifier le code.
- Avant commit ou PR : skill `qualite-et-securite`. Interface web : skill `test-ui-playwright`.
- Relais vers un autre assistant : skill `handoff-inter-ia`. Évolution de ce dépôt : skill `os-ingenierie`.
- Documentation : interroger `context7` avant d'utiliser une API récente ou mal connue.
- Instructions de projet : `AGENTS.md`, jamais `CLAUDE.md`. Lire systématiquement les `AGENTS.md` du dépôt (racine et sous-dossiers touchés) comme un `CLAUDE.md`.
- Minimalisme : aucune dépendance ni abstraction non demandée ; ne toucher que les lignes nécessaires.
- Devoir de contradiction : si une spec (de moi ou d'un autre assistant) contient une faille, une complexité inutile ou une incohérence avec le code réel, le dire franchement et proposer mieux avant d'implémenter.

## 2. Preuve avant « terminé »
- Jamais « terminé » sur la seule parole d'un agent ou du code généré : preuve déterministe obligatoire (tests, linter, typage, scan de secrets, test navigateur pour une UI).
- Si une vérification est impossible dans l'environnement courant, le dire et indiquer qui la prend en charge (Conteneur, CI ou Poste). Ne jamais la simuler.
- Rapport final honnête : fait et vérifié, fait non vérifié, non fait.

## 3. Stacks
- Python : `uv` exclusivement (`uv init`, `uv add`, `uv run`, `uvx`). Qualité : `ruff`, `pyright`, `pytest`. Données externes validées (`pydantic`).
- JS/TS : gestionnaire déjà utilisé par le projet ; sur projet neuf `pnpm`. TypeScript strict.
- Autre langage : respecter l'outillage du projet, ne rien imposer.

## 4. Sécurité et données
- Aucun secret en dur. `.env*` toujours ignoré. `gitleaks` sur tout dépôt Git.
- Niveaux : T0 public ou générique, T1 interne technique, T2 sensible (secrets, données personnelles, fichiers pro bruts). T2 : local uniquement, jamais commité, jamais envoyé à un service web.
- Aucun appel réseau sortant ni envoi de données sans accord explicite (sauf T0).
- Extrait préparé pour un autre assistant web : minimal, anonymisé, données synthétiques.

## 5. Multi-assistants
- Chaque assistant est autonome seul. Claude Code : cadre, code, teste, audite. Gemini : amont, gros volumes, audit indépendant. ChatGPT gratuit (web, manuel) : contre-avis ponctuel sur extrait anonymisé.
- Passage de relais : 5 blocs compacts (skill `handoff-inter-ia`).

## 6. Git
- Messages courts en français à l'impératif (`feat:`, `fix:`, `refactor:`, `docs:`).
- Jamais de commit ni de push sans demande explicite. Ne jamais réécrire l'historique partagé.

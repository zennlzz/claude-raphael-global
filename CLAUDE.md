# Règles globales — Raphaël

## 1. Orchestration multi-agents & cadrage
- **Cadrage avant code** : pour toute tâche non triviale (> 1 fichier ou logique métier), appliquer `spec-avant-code` : rédiger un plan court (objectif, fichiers touchés, cas limites, validation) et attendre validation avant d'écrire du code.
- **Délégation multi-agents** : appliquer `orchestration-agents` — découper les tâches indépendantes en subagents spécialisés (`wshobson/agents`), maintenir l'avancement dans `task_plan.md` / `findings.md` / `progress.md` (`planning-with-files`), et solliciter `codex` (`/codex:review` ou `/codex:adversarial-review`) en contre-audit sur les architectures sensibles ou bugs complexes.
- **Documentation & graphe d'impact** : interroger `context7` avant d'utiliser une API récente (Polars, DuckDB, Streamlit, Nixtla, Pandera, xlwings), et utiliser `code-review-graph` pour cibler uniquement les fichiers impactés lors des revues.
- **Outils actifs par projet** (via le `.mcp.json` du projet, jamais en global) :
  - `serena` en priorité pour la navigation par symboles, les références et les renommages sûrs lorsqu'il est actif.
  - `test-ui-playwright` pour toute modification d'interface HTML locale (`suivi_omni`) ou d'application Streamlit.
  - `fastexcel` comme moteur de lecture Excel avec Polars (`pl.read_excel(..., engine="calamine")`) et `xlsxwriter` pour les classeurs de synthèse générés de zéro.
- **Minimalisme** : ne pas introduire de dépendance ni d'abstraction non demandée. Modifier uniquement les lignes nécessaires.

## 2. Stack Python & conventions
- **Gestionnaire unique** : utiliser exclusivement `uv` (`uv init`, `uv add`, `uv run`, `uvx`). Ne jamais utiliser `pip` ni `poetry`.
- **Typage & contrats** : typer les signatures critiques, valider les données externes avec `pydantic` (config/objets) et `pandera` (DataFrames) dès l'ingestion.
- **Volume & performance** : privilégier `polars` (lazy) et `duckdb` pour les exports lourds ; ne convertir en `pandas` (`.to_pandas()`) qu'à la frontière d'un composant qui l'exige (`xlwings`, `streamlit-aggrid`).
- **Notebooks** : utiliser `marimo` (`.py` versionnable) plutôt que Jupyter.

## 3. Règles Excel & livrables métier
- **Intégrité des classeurs** : appliquer `audit-excel-ooxml` — ne jamais écraser les styles, mises en forme conditionnelles ni formules existantes. Injecter uniquement les valeurs cibles et vérifier par relecture après écriture.
- **Conversion documentaire** : utiliser `markitdown` pour extraire le contenu des PDF, DOCX ou XLSX de référence avant analyse.
- **Métier Supply / Retail** : appliquer `etl-supply-gdm` (calendriers commerciaux 4-5-4, normalisation des codes magasins, arrêtés à J-1).

## 4. Sécurité & hygiène Git
- **Confidentialité** : aucun appel réseau externe ni envoi de données métier sans validation explicite. Aucun secret ou token en dur (variables d'environnement uniquement).
- **Validation avant commit** : `uv run ruff check`, `uv run pyright` et `uv run pytest` doivent passer ; vérifier que `gitleaks` passe sur tout dépôt Git (hook `pre-commit` installé par `init-project`).
- **Commits propres** : messages courts en français à l'impératif (`feat:`, `fix:`, `refactor:`, `docs:`).

---
name: orchestration-agents
description: Déléguer plusieurs sous-tâches indépendantes à des subagents en parallèle, avec des périmètres de fichiers disjoints, une trace persistante et un ciblage d'impact. À utiliser quand un chantier se découpe en lots qui ne s'écrivent pas dans les mêmes fichiers.
---

# Orchestration multi-agents

## Quand déléguer
- Lots indépendants : le résultat d'un lot ne conditionne pas un autre.
- Lecture ou recherche large : un subagent en lecture seule évite de saturer le contexte principal.
- Sinon, rester sur un seul fil : une délégation inutile coûte plus qu'elle ne rapporte.

## Règles de découpage
1. Un lot = un objectif, une liste de fichiers, une preuve attendue. Les listes de fichiers sont **disjointes** entre lots parallèles.
2. L'agent principal garde l'architecture, l'intégration et la synthèse. Il ne délègue pas la décision.
3. Brief autonome pour chaque subagent : contexte, fichiers autorisés, interdits, preuve à fournir. Un subagent ne voit pas la conversation.
4. Rien n'est accepté sur parole : relancer la preuve (tests, linter, diff) avant d'intégrer un lot.

## Modèle par type de tâche
| Tâche | Modèle |
|---|---|
| Conception, décision difficile à défaire, raisonnement long | opus |
| Production courante (écrire, corriger, construire, contrôler) | sonnet |
| Lecture seule, inspection, relecture rapide | haiku |

Les agents du plugin `raphael-core` portent déjà leur modèle dans leur en-tête.

## Trace persistante
Sur un chantier de plus d'une session, tenir à la racine du projet `task_plan.md` (étapes, statut, dépendances), `findings.md` (découvertes, décisions) et `progress.md` (journal horodaté, tests validés). Le plugin `planning-with-files` les entretient.

## Ciblage d'impact
Avant de clore une modification sensible, lister avec `code-review-graph` les appelants et tests touchés, puis relire uniquement ces zones. Pour un avis indépendant sur une décision d'architecture, utiliser le skill `handoff-inter-ia`.

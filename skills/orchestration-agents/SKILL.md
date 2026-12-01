---
name: orchestration-agents
description: Orchestrer plusieurs subagents spécialisés en parallèle, garder une trace visible des tâches et croiser les audits avec Codex.
---

# Orchestration Multi-Agents & Traçabilité

## 1. Découpage par spécialité
- Ne jamais tout faire dans un seul fil monolithique quand des sous-tâches sont indépendantes (ex. ingestion ETL vs tests vs UI).
- Lancer des subagents spécialisés en parallèle (`wshobson/agents` ou subagents dédiés) avec un périmètre de fichiers strictement disjoint pour éviter tout conflit d'écriture.
- Garder l'agent principal concentré sur l'architecture, l'intégration et la synthèse finale.

## 2. Suivi persistant sur fichiers (planning-with-files)
Sur tout chantier multi-étapes, maintenir à la racine du projet :
- `task_plan.md` : étapes cochables, statut de chaque agent et dépendances.
- `findings.md` : découvertes techniques, schémas de données, décisions d'architecture.
- `progress.md` : journal horodaté des actions réalisées et des tests validés.

## 3. Contre-audit croisé & graphe d'impact
- Avant de clore une modification critique (moteur de calcul, pipeline Excel, migration de schéma), interroger `code-review-graph` pour isoler les appelants/tests impactés, puis lancer un contre-audit via `/codex:review` ou `/codex:adversarial-review` (`codex-plugin-cc`).

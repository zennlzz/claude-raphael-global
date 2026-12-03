---
name: spec-avant-code
description: Cadrer toute modification non triviale avant d'écrire du code (objectif, périmètre, interfaces, cas limites, plan découpé, critères de validation). À utiliser dès qu'une demande touche plusieurs fichiers, change une règle de calcul, une interface ou un format sensible. Pas pour un correctif d'une ligne.
---

# Cadrage avant implémentation

Le cadrage est proportionnel au risque. Choisir le niveau, pas plus.

| Niveau | Quand | Livrable |
|---|---|---|
| Court | 2 à 3 fichiers, comportement clair | 5 lignes : objectif, fichiers, test de preuve |
| Standard | logique métier, interface publique, migration | la spec ci-dessous, moins de 25 lignes |
| Large | nouveau module ou chantier de plusieurs jours | spec + découpage en lots + `task_plan.md` (skill `orchestration-agents`) |

## Contenu de la spec
1. **Objectif et hors-périmètre** : 2 phrases au maximum.
2. **Interfaces** : entrées, sorties, fichiers créés ou modifiés.
3. **Cas limites et risques** : valeurs vides ou nulles, bornes, concurrence, volumes, compatibilité, données sensibles (niveau T0, T1 ou T2).
4. **Plan** : 3 à 6 étapes atomiques et vérifiables, avec le lot confié à chaque subagent s'il y en a.
5. **Preuves de validation** : commande exacte qui prouvera chaque étape (tests, linter, typage, scan de secrets, test navigateur).

## Règles
- Relire le code réel avant de promettre quoi que ce soit : une spec incohérente avec le code existant se corrige ici, pas pendant l'implémentation.
- Si la demande contient une faille, une complexité inutile ou un choix plus simple, le dire et proposer l'alternative avant d'écrire du code.
- Arrêt : présenter la spec puis attendre la validation explicite, sauf si un plan validé est déjà fourni.
- Ne pas combiner ce skill avec `spec-kit` et `planning-with-files` sur le même dépôt : choisir un seul outil de planification par projet.

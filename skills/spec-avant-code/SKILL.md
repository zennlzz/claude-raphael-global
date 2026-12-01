---
name: spec-avant-code
description: Cadrer et découper toute fonctionnalité, script ETL, évolution de classeur ou refonte non triviale avant d'écrire du code.
---

# Cadrage avant implémentation

Déclencher ce workflow dès qu'une demande touche plus d'un fichier, modifie une règle de calcul métier ou implique un format de fichier sensible (Excel, XML, PDF).

## Étapes obligatoires
1. **Objectif & périmètre** : reformuler en 2 phrases maximum le résultat attendu et ce qui est explicitement hors périmètre.
2. **Fichiers & interfaces** : lister les fichiers créés ou modifiés, les entrées attendues et les sorties produites.
3. **Cas limites & risques** : identifier les pièges concrets (dates de clôture, valeurs nulles vs zéros, divisions par zéro, formules Excel, volumes mémoire).
4. **Plan d'exécution** : découper en 3 à 6 étapes atomiques vérifiables en précisant quel subagent prend chaque lot.
5. **Critères de validation** : préciser comment le résultat sera contrôlé (tests `pytest`, relecture cellule par cellule, contrôle de cohérence).

## Règle d'arrêt
- Présenter cette spec de manière concise (< 25 lignes) et **attendre la validation explicite** avant de modifier les fichiers, sauf si l'utilisateur a déjà fourni un plan validé.

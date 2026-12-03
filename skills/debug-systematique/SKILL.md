---
name: debug-systematique
description: Méthode anti-tâtonnement pour un bug ou un comportement inattendu (reproduire, isoler la cause racine, formuler une hypothèse testable, correctif minimal, test de non-régression). À utiliser avant de modifier le code d'un composant qui échoue.
---

# Débogage systématique

Ne modifier aucun code tant que la cause n'est pas isolée.

1. **Reproduire** : une commande ou un test qui échoue de façon répétable. Sans reproduction, chercher d'abord comment l'obtenir.
2. **Observer** : lire le message d'erreur en entier, la trace, les logs, la version des dépendances, le dernier changement (`git log`, `git diff`). Noter les faits, pas les impressions.
3. **Isoler** : réduire le cas (entrée minimale, module seul) jusqu'à ce que la cause soit la seule variable. Lire le code en cause plutôt que deviner.
4. **Hypothèse unique** : « le bug vient de X parce que Y », avec une prédiction vérifiable. Tester cette seule hypothèse (log ciblé, assertion, test).
5. **Correctif minimal** : corriger la cause racine une fois, dans le code partagé, après avoir listé tous les appelants. Pas de contournement local.
6. **Non-régression** : ajouter le test qui échouait avant le correctif, puis lancer toute la suite pertinente.

## Garde-fous
- Deux hypothèses infirmées de suite : revenir à l'étape 2 et relire plus large.
- Ne jamais désactiver, ignorer ou assouplir un test pour obtenir du vert.
- Rapport final : cause racine, correctif, preuve (commande et résultat), risque résiduel.

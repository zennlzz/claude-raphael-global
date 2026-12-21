---
name: pr-check
description: Contrôle avant PR — lance scripts/check.sh, relit le diff avec REVIEW.md, rend un verdict. Ne merge ni ne pousse jamais.
disable-model-invocation: true
---

# Contrôle avant PR

1. `git status` : arbre propre ou changements attendus. Si la branche est `main`, s'arrêter.
2. `bash scripts/check.sh` : montrer la sortie réelle. Un échec bloque le verdict.
3. Lire `REVIEW.md`, puis `git diff main...HEAD`. Relire chaque fichier modifié contre ses règles.
4. Rendre : ✅ prêt / ⚠️ réserves / ❌ bloquant, avec fichier:ligne pour chaque point.
5. Ne jamais pousser, ouvrir ni fusionner de PR sans demande explicite.

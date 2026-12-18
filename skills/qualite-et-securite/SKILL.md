---
name: qualite-et-securite
description: Garde-fou avant commit ou PR (lint, types, tests, ciblage d'impact, scan de secrets, relecture du diff) avec preuves déterministes. À utiliser avant tout commit, PR ou déclaration « terminé » sur du code.
---

# Qualité et sécurité avant livraison

Rien n'est « terminé » sans preuve exécutée. Lancer les commandes réelles, ne pas les supposer passées.

## Contrôles
| Contrôle | Python | JS / TS |
|---|---|---|
| Lint | `uv run ruff check` | `pnpm lint` (ou le gestionnaire du projet) |
| Typage | `uv run pyright` | `pnpm typecheck` |
| Tests | `uv run pytest` | `pnpm test` |
| Secrets | `gitleaks dir .` puis `gitleaks git .` | idem |
| Impact | `code-review-graph` : lister appelants et tests touchés | idem |

Autre langage : utiliser les contrôles déclarés par le projet (justfile, Makefile, CI).

En complément :
- Workflows modifiés : `actionlint` sur `.github/workflows/*.yml`.
- `semgrep` (optionnel, à la demande, non installé par le socle) : analyse statique en plus de `gitleaks`, qui ne cherche que les secrets.

## Relecture du diff
1. `git diff` complet, fichier par fichier : tout changement est intentionnel et expliqué.
2. Aucun fichier de données, `.env*` ni secret ajouté. `git status` à la main.
3. Aucun test supprimé, ignoré ou assoupli pour obtenir du vert.
4. Dépendances ajoutées : justifiées, une par une.

## Si un contrôle est impossible ici
Le dire, nommer qui le prend en charge (le conteneur, la CI ou le poste hôte) et ne jamais afficher un résultat simulé.

## Rapport
Trois listes : **fait et vérifié** (avec la commande), **fait non vérifié**, **non fait**. Terminer par le risque résiduel.

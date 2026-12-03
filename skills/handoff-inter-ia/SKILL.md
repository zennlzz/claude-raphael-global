---
name: handoff-inter-ia
description: Passer le relais entre Claude, Gemini et ChatGPT gratuit avec un résumé compact en 5 blocs et la bonne anonymisation. À utiliser pour obtenir un avis indépendant, déléguer un gros volume de lecture ou casser un biais de confirmation.
---

# Passage de relais entre assistants

Chaque assistant reste autonome seul. Le relais sert à croiser les avis, pas à contourner un blocage.

## Qui fait quoi
| Assistant | Rôle naturel | Données autorisées |
|---|---|---|
| Claude Code | cadrer, implémenter, tester, auditer en local | T0, T1, T2 (local uniquement) |
| Gemini | architecture amont, très gros volumes, audit indépendant d'un livrable | T0, T1 ; T2 seulement dans un espace privé et payant |
| ChatGPT gratuit (web, copié à la main) | contre-avis ponctuel : algorithme, regex, arbitrage, formulation | T0, et T1 généralisé. Jamais T2 |

## Format du relais : 5 blocs
1. **Objectif** : ce qu'on cherche, en 2 phrases.
2. **État vérifié** : ce qui est prouvé (commande, résultat), séparé de ce qui est supposé.
3. **Décisions et invariants** : ce qui est tranché et ne doit pas bouger.
4. **Angles morts et risques** : ce qui n'a pas été vérifié, les hypothèses fragiles.
5. **Prochaine action** et **niveau de sensibilité** (T0, T1 ou T2) de l'extrait joint.

## Anonymisation avant ChatGPT gratuit (ou tout service web)
1. Réduire à l'extrait minimal qui reproduit la question.
2. Remplacer noms, identifiants, chemins, URL internes et valeurs réelles par des termes génériques ou des données synthétiques de même forme.
3. Retirer tout secret, jeton, adresse, donnée personnelle ou fichier pro brut.
4. Relire l'extrait une fois : si un doute subsiste sur un élément, le retirer.

## Préparer un pack avec `repomix`
Toujours filtrer : jamais un dépôt entier par défaut. Écrire le pack hors du dépôt.

- Gemini (T0/T1) : `repomix --include "src/**,README.md" --ignore "**/.env*,data/**,**/*.csv,**/*.xlsx" -o ../pack-gemini.xml`
- ChatGPT gratuit : le plus petit extrait possible, `repomix --include "src/module.py" -o ../extrait.xml`, puis anonymiser à la main (section précédente).

La détection de secrets de `repomix` reste activée (pas de `--no-security-check`) mais n'anonymise rien et ne remplace pas la relecture. T2 : aucun pack.

## Au retour
Traiter la réponse comme une hypothèse. La vérifier par une preuve déterministe avant de l'intégrer. Si elle contredit le code réel, le dire plutôt que de s'aligner.

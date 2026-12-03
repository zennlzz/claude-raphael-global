---
name: test-ui-playwright
description: Vérifier dans un vrai navigateur le rendu, la console JavaScript et les parcours d'une interface (frontend, fullstack, page HTML locale, tableau de bord) via playwright-mcp. À utiliser après toute modification d'interface, avant de la déclarer terminée.
---

# Validation navigateur avec Playwright MCP

Prérequis : le preset `project-web` (ou un `.mcp.json` équivalent) active `playwright` dans le projet. Sans lui, le dire et proposer d'ajouter le preset plutôt que simuler le test.

## Protocole
1. **Démarrer** l'application ou le serveur de test en local et noter l'URL (par exemple `http://localhost:5173`, `http://localhost:8501` ou un fichier HTML local).
2. **Console et réseau** : aucune erreur JavaScript, aucune requête en échec au chargement initial.
3. **Parcours critique** : exécuter les actions clés de l'interface (navigation, formulaire, filtre, export, état vide, état d'erreur).
4. **Rendu** : vérifier en largeur desktop puis réduite (environ 390 px) l'absence de débordement, de texte tronqué ou de composant cassé.
5. **Clôturer** : arrêter les serveurs lancés pour le test et résumer ce qui est validé, corrigé ou resté ouvert.

## Règles
- Utiliser des données de test synthétiques, jamais de données réelles sensibles (niveau T2).
- Un échec visible se corrige puis se re-teste ; ne pas conclure sur une capture seule.
- Si un test reproductible vaut la peine d'être gardé, l'écrire dans la suite de tests du projet.

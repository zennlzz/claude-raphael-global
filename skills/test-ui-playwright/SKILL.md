---
name: test-ui-playwright
description: Vérifier automatiquement le rendu, la console JavaScript et les parcours utilisateur des apps Streamlit et des pages HTML locales via playwright-mcp.
---

# Validation UI navigateur avec Playwright MCP

Déclencher ce skill après toute modification d'une application Streamlit ou d'une page HTML/JS autonome (ex. `suivi_omni`).

## Protocole de vérification
1. **Démarrage local** : ouvrir l'URL locale (`http://localhost:8501` pour Streamlit, ou fichier/serveur local pour une page HTML).
2. **Contrôle console & réseau** : vérifier qu'aucune erreur JavaScript (`console.error`, exception non interceptée) ni erreur de chargement ne survient au rendu initial.
3. **Parcours critique** : tester les interactions clés (sélection de mois, dépôt de fichier de test, filtres, clics boutons d'export, navigation entre onglets).
4. **Contrôle visuel** : vérifier l'absence de débordement de tableaux, textes tronqués ou composants cassés en desktop et en largeur réduite.
5. **Clôture propre** : fermer les processus de serveur de test lancés temporairement et résumer les points validés ou corrigés.

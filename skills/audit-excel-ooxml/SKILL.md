---
name: audit-excel-ooxml
description: Écrire, modifier et auditer des classeurs Excel (.xlsx/.xlsm) sans altérer les formules, styles, graphiques ni mises en forme.
---

# Intégrité et audit des classeurs Excel

## 1. Préservation stricte de la structure
- **Interdiction de réécriture destructive** : ne jamais écraser un classeur maître existant via `pandas.to_excel()` ou un export générique qui détruit les styles, largeurs de colonnes, fusions, validations de données ou graphiques natifs.
- **Protection des formules** : ne jamais remplacer une cellule contenant une formule (`=` en début de chaîne ou balise `<f>` en OOXML).
- **Règle d'écriture** : par défaut, n'injecter des valeurs que dans les cellules cibles vides. N'écraser une valeur existante que si l'option de recalcul explicite est activée.

## 2. Outils d'intervention selon le contexte
- **Pilotage Excel Windows (avec recalcul formules/macros)** : utiliser `xlwings` en ciblant précisément les plages et en restaurant les paramètres d'application (`screen_updating`, `calculation`).
- **Édition headless / serveur / navigateur** : privilégier la modification ciblée des feuilles XML (`xl/worksheets/sheetN.xml`) dans l'archive ZIP `.xlsx` afin de conserver 100 % des styles et objets d'origine, ou `openpyxl` sur des cellules unitaires sans toucher aux onglets non concernés.

## 3. Relecture et contrôle qualité obligatoires
- **Relecture après écriture** : rouvrir systématiquement le classeur produit et vérifier cellule par cellule que chaque valeur écrite correspond à la valeur calculée (tolérance numérique `1e-12`). Bloquer le livrable au moindre écart.
- **Contrôle statistique des anomalies** : comparer les séries par magasin au mois précédent (M-1) et signaler les `#N/A`, `#DIV/0!`, passages à `0` et écarts dépassant `6 * MAD` (`1.4826 * mediane(|x - mediane|)`).

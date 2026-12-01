---
name: etl-supply-gdm
description: Appliquer les règles métier Supply Chain / Retail GDM (calendrier commercial 4-5-4, codes magasins, arrêtés J-1, exports BI volumineux).
---

# Règles métier Supply & ETL GDM

## 1. Calendrier commercial 4-5-4 (semaines ISO par mois)
Utiliser le découpage commercial GDM pour les moyennes mensuelles d'approvisionnement (et non le calendrier civil) :
- **2025** : `[5, 4, 4, 4, 4, 4, 5, 5, 4, 5, 4, 4]` (52 semaines)
- **2026** : `[4, 5, 4, 4, 4, 5, 4, 5, 5, 4, 4, 5]` (53 semaines — nov. 2026 = S45 à S48 ; le lundi 30/11 bascule en S49 sur décembre)
- **2027** : `[4, 4, 5, 4, 4, 5, 4, 4, 5, 4, 4, 5]` (52 semaines, à ajuster si calendrier officiel différent)
- **Distinction Macro / Micro** : les moyennes mensuelles macro s'appuient sur les semaines commerciales du mois, tandis que les photos micro hebdomadaires (ex. taux de rupture J-1) prennent le dernier lundi civil du mois (ou le lundi suivant selon la règle du rapport).

## 2. Règle d'arrêté à J-1
- Les exports BI Digital et StoreReport contiennent des données arrêtées à J-1.
- Pour couvrir intégralement un mois M (y compris le dernier jour, ex. clôture Black Friday au 30/11), l'extraction doit impérativement être datée à partir du **1er du mois M+1**. Un fichier créé le dernier jour du mois M correspond au mois M-1 complet.

## 3. Normalisation & contrats de données
- **Codes magasins** : convertir en entier propre (`int`), supprimer les zéros initiaux, les suffixes `.0` et les mentions `- GDM` sur les libellés.
- **Validation stricte** : valider les colonnes, types et bornes via `pandera` (DataFrames) et `pydantic` (paramètres) dès l'ingestion, avant tout calcul.
- **Valeurs manquantes** : ne jamais confondre une absence de donnée (`null` / `#N/A`), une division par zéro (`#DIV/0!`) et un zéro réel (`0`).

## 4. Performance sur exports lourds
- Ne jamais charger en mémoire les onglets détaillés inutiles (ex. `Magasin A LA LIGNE` > 100 Mo) si un onglet agrégé suffit.
- Utiliser `polars` (mode `scan_*` / lazy) ou `duckdb` pour les jointures et agrégations multi-fichiers.

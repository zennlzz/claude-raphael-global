# Évaluations des agents

Méthode (Bowne-Anderson ; Husain et Shankar) :

1. Prendre 10 à 20 vraies tâches, chacune avec un critère de réussite écrit et le résultat attendu (totaux, colonnes, valeurs).
2. Relire à la main 20 à 50 sorties après un changement important : pass ou fail, plus la raison en une ligne.
3. Noter chaque échec dans `errors.tsv`, regrouper par catégorie, compter. Corriger la catégorie la plus fréquente d'abord.
4. Transformer un échec répété en vérification par code (total recalculé, colonne présente). Juge LLM seulement pour le subjectif, calibré sur tes propres labels.
5. Changer une seule chose à la fois, relancer les mêmes cas, comparer pass/fail cas par cas.

Pas de rubrique écrite avant d'avoir lu des sorties réelles. Jamais de données d'entreprise dans le dépôt : décrire le cas, pas le fichier.

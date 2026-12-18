# Review instructions

Un échec ici, c'est un secret ou une donnée T2 commitée, ou un script d'installation qui écrase `~/.claude` sans sauvegarde. C'est toujours Important.

- Toute affirmation sur le comportement cite un fichier et une ligne.
- `CLAUDE.md` reste sous 90 lignes (contrôlé par `scripts/validate.py`) et ne contient aucune règle métier de projet.
- Un script modifié doit rester valide en bash et en PowerShell : vérifier les deux versions.
- Ignorer ce que la CI vérifie déjà (shellcheck, PSScriptAnalyzer, gitleaks).
- Style et nommage = Nit. Cinq au maximum.

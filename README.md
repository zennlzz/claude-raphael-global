# claude-raphael-global

Config Claude Code personnelle, indépendante de tout projet.

## Installer (une fois, sur ta machine)

    git clone https://github.com/zennlzz/claude-raphael-global.git
    bash claude-raphael-global/install.sh

Le script écrit dans `~/.claude` : règle de routage (`CLAUDE.md`), marketplaces et plugins activés (`settings.json`, sauvegarde en `.bak`).
Relançable sans doublons. Ensuite, redémarrer Claude Code.

## Contenu du plugin `raphael-core`

- 22 sous-agents, un modèle fixé chacun : opus (conception), sonnet (production), haiku (lecture seule).
- 3 skills perso : `developing-with-streamlit`, `landing-page-design`, `web-design-engineer`.
- Hook `SubagentStart`/`SubagentStop` : affiche `▶ agent → modèle` et journalise dans `~/.claude/subagent-log.tsv`.

## Limites connues

- Les noms de marketplaces `superpowers-marketplace` et `anthropic-agent-skills` n'ont pas été vérifiés.
- Dépôt privé : Claude Code doit avoir un accès GitHub à `zennlzz`.
- Chaque plugin activé ajoute ses descriptions de skills au contexte de chaque session.

## Suivi d'utilisation par modèle

- Status line (`statusline.sh`, installée par `install.sh` seulement si aucune status line n'existe) : ligne `ccusage statusline` (modèle actif, coût session / jour / bloc de 5 h) suivie de `agents opus:N sonnet:N haiku:N`, soit les lancements de sous-agents du jour d'après `~/.claude/subagent-log.tsv`.
- `ccusage` seul ne sépare pas le coût par modèle en direct. Pour la répartition par modèle : `npx ccusage daily --breakdown`. Pour le bloc de 5 h en cours : `npx ccusage blocks --active`.
- `DO_NOT_TRACK=1` est positionné dans la status line pour couper le ping quotidien de ccusage.
- Non confirmé : si ccusage compte l'usage des sous-agents, et si `--breakdown` marche hors `daily` et `monthly`.
- Si `claude-hud` a déjà défini une status line, `install.sh` ne la remplace pas.

## Règles et évaluations

`user/CLAUDE.md` contient les règles d'exécution. `evals/` contient la méthode et `errors.tsv`. Les agents Excel ont `memory: user` (champ lu dans la doc, effet non testé).

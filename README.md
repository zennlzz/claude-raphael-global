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

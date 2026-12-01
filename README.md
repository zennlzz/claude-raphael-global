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

- Le nom de marketplace `anthropic-agent-skills` n'a pas été vérifié. `superpowers` a été retiré à la demande de l'utilisateur.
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

## Outils et dépôts ajoutés (étoiles GitHub au 30 nov. 2026)

| Dépôt | Étoiles | Comment |
|---|---|---|
| `ccusage/ccusage` | 19 681 | `npx ccusage` (status line, `daily --breakdown`) |
| `microsoft/markitdown` | 199 147 | `bash tools.sh` |
| `wshobson/agents` | 43 087 | marketplace `claude-code-workflows`; seuls `python-development`, `developer-essentials`, `security-scanning` sont activés (93 plugins au total, n'en activer que ce qui sert) |
| `OthmanAdi/planning-with-files` | 28 308 | plugin `planning-with-files` : plan sur disque réinjecté à chaque tour. Benchmarks fournis par l'auteur seulement |
| `matt1398/claude-devtools` | 4 057 | Optionnel, hors script : `brew install --cask claude-devtools` (macOS) ou `docker run -p 3456:3456 -v ~/.claude:/data/.claude:ro claude-devtools` après `docker build -t claude-devtools .` dans son dépôt. Montre les arbres de sous-agents, tokens et coût par agent ; usage par modèle et mise à jour en direct non confirmés |

| `haris-musa/excel-mcp-server` | 4 390 | Serveur MCP (environ 50 outils : classeurs, formules, TCD, graphiques ; Excel non requis). Activé par `EXCEL_DIR="$HOME/Documents/excel" bash install.sh`, nécessite `uv`. Édition VBA coupée par défaut |

Non installé : `Dicklesworthstone/destructive_command_guard` (6 382 étoiles), un hook qui bloque les commandes destructrices. Sa licence est une licence maison « MIT avec clause OpenAI/Anthropic » que je n'ai pas pu lire : à lire avant usage (`brew install dicklesworthstone/tap/dcg` puis `dcg install`, qui modifie `~/.claude/settings.json`).

Listes de référence, rien à installer : `hesreallyhim/awesome-claude-code` (59 118), `VoltAgent/awesome-agent-skills` (37 670).

## Codex (OpenAI)

- Plugin `codex@openai-codex` (`openai/codex-plugin-cc`, 35,6 k étoiles, Apache-2.0) : activé par `install.sh`. Commandes `/codex:review`, `/codex:rescue`, `/codex:setup`. Il utilise le binaire `codex` : `brew install --cask codex` ou `npm install -g @openai/codex`, puis `codex login`. Node 18.18 ou plus pour le plugin. Le « review gate » peut vider vite les limites d'usage : ne pas l'activer sans raison.

## Test

`bash check.sh` : lecture seule. Vérifie que les 50 dépôts de `repos.txt` répondent sur GitHub, que la config `~/.claude` est en place, que les outils (markitdown, codex, uv, npx, ccusage, token-monitor...) tournent, et que les bibliothèques Python optionnelles sont présentes. Affiche OK, ECHEC ou « optionnel absent » pour chaque ligne, puis un total. Code de sortie 0 seulement s'il n'y a aucun ECHEC.

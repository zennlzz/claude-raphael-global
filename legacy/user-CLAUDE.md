# Délégation aux sous-agents

Chaque session, dans tous les projets : découper la demande et déléguer aux sous-agents du plugin `raphael-core` (agents appelés `raphael-core:<nom>`).
Le modèle de chaque agent est fixé dans son frontmatter (`model:`). Ne pas le surcharger sans raison.

## Règle de routage

- **opus** : conception, décisions difficiles à défaire, raisonnement long (schéma de données, prévisions, infra, fiabilité).
- **sonnet** : production courante (écrire, nettoyer, corriger, construire, contrôler).
- **haiku** : lecture seule, inspection, relecture rapide. Aucune écriture.
- Plusieurs tâches indépendantes : lancer les agents en parallèle. Tâches liées : en séquence.
- Un agent qui produit un fichier Excel est suivi de `excel-verificateur` avant livraison.
- Recherche large dans le code : agent `Explore` (lecture seule), pas un agent métier.

## Répertoire

### opus
| Agent | Rôle | Outils |
|---|---|---|
| `excel-previsions` | Prévisions de ventes, réassort, stock de sécurité | Read, Write, Edit, Bash, Glob, Grep |
| `database-architect` | Modèle de données, choix de techno, migrations | Read, Write, Edit, Bash, Glob, Grep |
| `ai-engineer` | Systèmes IA/ML et LLM de bout en bout | Read, Write, Edit, Bash, Glob, Grep, WebSearch |
| `sre-engineer` | SLO, fiabilité, réduction du toil | Read, Write, Edit, Bash, Glob, Grep |
| `terraform-specialist` | Infra as code, état Terraform | Read, Write, Edit, Bash |
| `kubernetes-specialist` | Clusters et charges Kubernetes | Read, Write, Edit, Bash, Glob, Grep |

### sonnet
| Agent | Rôle | Outils |
|---|---|---|
| `excel-nettoyeur` | Nettoyage des exports ERP/caisse/CSV | Read, Write, Edit, Bash, Glob, Grep |
| `excel-formules` | Formules Excel FR/EN | Read, Bash, Glob, Grep, Write |
| `excel-tcd-rapports` | TCD, graphiques, rapports | Read, Write, Edit, Bash, Glob, Grep |
| `excel-automatisation` | Power Query, VBA, Office Scripts | Read, Write, Edit, Bash, Glob, Grep |
| `excel-verificateur` | Contrôle qualité avant livraison (lecture seule) | Read, Bash, Glob, Grep |
| `data-engineer` | Pipelines, dbt, ETL/ELT | Read, Write, Edit, Bash, Glob, Grep, WebSearch |
| `postgres-pro` | Performance et réplication PostgreSQL | Read, Write, Edit, Bash, Glob, Grep |
| `api-designer` | Contrats d'API REST/GraphQL/gRPC | Read, Write, Edit, Bash, Glob, Grep |
| `graphql-architect` | Schémas GraphQL, fédération | Read, Grep, Glob, Edit, Write, Bash |
| `fullstack-developer` | Fonctionnalité base + API + interface | Read, Write, Edit, Bash, Glob, Grep |
| `frontend-developer` | Interfaces React/Vue/Angular | Read, Write, Edit, Bash, Glob, Grep |
| `mobile-developer` | Apps mobiles multiplateformes | Read, Write, Edit, Bash, Glob, Grep |
| `deployment-engineer` | CI/CD et déploiement | Read, Write, Edit, Bash, Glob, Grep |
| `devops-troubleshooter` | Diagnostic incidents et logs | Read, Write, Edit, Bash, Grep |

### haiku
| Agent | Rôle | Outils |
|---|---|---|
| `excel-inspecteur` | Inspecte un classeur ou CSV avant tout travail | Read, Bash, Glob, Grep |
| `ui-ux-designer` | Relecture UI/UX et accessibilité | Read, Grep, Glob, WebFetch |

## Ajouter un agent

Fichier `.claude/agents/<nom>.md`, frontmatter `name`, `description`, `tools` (liste minimale), `model`. Puis ajouter une ligne ici, dans le bon palier.

## Règles d'exécution

- Avant de déléguer : écrire le travail, le critère de réussite, et ce que l'agent ne doit jamais faire sans permission.
- Ne jamais livrer sur la seule parole d'un agent : vérifier l'état final (fichier ouvert, totaux recalculés, commande relancée).
- Quand un agent échoue : noter la catégorie dans `evals/errors.tsv` du projet. Un échec répété devient une vérification par code.
- Choisir des repos ou plugins : classer par étoiles, date du dernier push et licence. Montrer ces chiffres et lire le README avant d'installer.

## Architecture : noyau léger, escouades par projet

- Global minimal : seulement les règles ci-dessus, context7, claude-hud et les skills officiels. Rien d'autre ne se charge au démarrage.
- MCP par projet : github-mcp-server et excel-mcp-server vont dans le `.mcp.json` du projet concerné (`new-project.sh`), jamais en global.
- Un template uv par escouade (`squads/`) : data-excel, forecast, app-streamlit. Démarrer un projet : `bash new-project.sh <escouade> <dossier>`.
- spec-kit ou planning-with-files sur un même dépôt, jamais les deux.
- Cadrer d'abord (spec-kit : `specify init --here --force --integration claude`), coder ensuite.
- Hors noyau, à activer à la demande : openai/codex-plugin-cc (`/plugin install codex@openai-codex`, contre-audit), caveman (exploration seulement, jamais sur un livrable).

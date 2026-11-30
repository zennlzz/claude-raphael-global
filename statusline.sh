#!/usr/bin/env bash
# Status line : ligne ccusage (modèle actif, coût session/jour/bloc 5 h) + nombre de lancements de sous-agents aujourd'hui par modèle.
in=$(cat)
base=$(printf '%s' "$in" | DO_NOT_TRACK=1 npx -y ccusage statusline 2>/dev/null)
c=$(awk -F'\t' -v d="$(date +%F)" '$2=="start" && index($1,d)==1 {n[$5]++} END{printf "opus:%d sonnet:%d haiku:%d", n["opus"], n["sonnet"], n["haiku"]}' "$HOME/.claude/subagent-log.tsv" 2>/dev/null)
printf '%s | agents %s\n' "$base" "${c:-opus:0 sonnet:0 haiku:0}"

#!/usr/bin/env python3
"""Hook SubagentStart/SubagentStop: affiche quel agent tourne et avec quel modèle, et l'ajoute au journal."""
import json, os, re, sys, time

ev = sys.argv[1]  # start | stop
d = json.load(sys.stdin)
name = (d.get("agent_type") or "?").split(":")[-1]  # un agent de plugin arrive préfixé "plugin:agent"

def model_of(n):
    plugin = os.environ.get("CLAUDE_PLUGIN_ROOT", "")
    # le projet prime, puis l'utilisateur, puis ce plugin
    for base in (os.path.join(d.get("cwd") or ".", ".claude/agents"), os.path.expanduser("~/.claude/agents"), os.path.join(plugin, "agents")):
        try:
            head = open(os.path.join(base, n + ".md"), encoding="utf-8").read(2000)
        except OSError:
            continue
        m = re.search(r"^model:\s*(\S+)", head, re.M)
        if m:
            return m.group(1)
    return "hérité de la session"  # agents natifs (Explore, Plan...) ou sans model:

model = model_of(name)
log = os.path.expanduser("~/.claude/subagent-log.tsv")
os.makedirs(os.path.dirname(log), exist_ok=True)
with open(log, "a", encoding="utf-8") as f:
    f.write(f"{time.strftime('%F %T')}\t{ev}\t{d.get('session_id', '')}\t{name}\t{model}\n")
# Modèle lu dans le fichier de l'agent : une surcharge au lancement n'apparaît pas ici.
print(json.dumps({"systemMessage": f"{'▶' if ev == 'start' else '■'} {name} → modèle déclaré : {model}"}, ensure_ascii=False))

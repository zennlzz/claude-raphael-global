#!/usr/bin/env python3
"""Hook PreToolUse sur Bash : refuse ou fait confirmer quelques commandes destructrices.

Filet contre les accidents, pas une barrière de sécurité : variables, scripts et « python -c » le contournent.
shortcut: le corps d'un heredoc est lu comme des commandes, l'analyser à part si les faux refus gênent.
"""
from __future__ import annotations

import json
import os
import re
import shlex
import sys

HOME = os.path.expanduser("~").rstrip("/")
SEPARATORS = set(";&|()\n")
SHELLS = {"bash", "sh", "zsh"}
# Mots qui précèdent la vraie commande.
WRAPPERS = {"sudo", "env", "nohup", "time", "command", "xargs", "then", "do", "else", "if", "!", "{"}
SECRET_FILE = re.compile(r"^\.env($|[.*?])")
# Groupe 1 : chaîne ou caractère échappé, à garder. Sinon : commentaire, à retirer.
COMMENT = re.compile(r"""('[^']*'|"(?:\\.|[^"\\])*"|\\.)|(?<!\S)#[^\n]*""")


def segments(command: str):
    """Découpe en commandes simples, sans couper à l'intérieur des guillemets."""
    text = command.replace("\\\n", " ").replace("`", ";")
    text = COMMENT.sub(lambda m: m.group(1) or "", text)
    lexer = shlex.shlex(text, posix=True, punctuation_chars="();<>|&\n")
    lexer.whitespace = " \t\r"
    lexer.whitespace_split = True
    lexer.commenters = ""
    try:
        tokens = list(lexer)
    except ValueError:  # guillemet non fermé : découpage grossier plutôt que rien
        tokens = re.sub(r"([;&|()<>\n])", r" \1 ", text).split(" ")
    current: list[str] = []
    for token in tokens:
        if token and set(token) <= SEPARATORS:
            yield current
            current = []
        elif token:
            current.append(token)
    yield current


def program(words: list[str]) -> tuple[str, list[str]]:
    """Nom de la commande et ses arguments, après VAR=x, sudo et consorts."""
    wrapped = skip = False
    for i, word in enumerate(words):
        if skip or re.match(r"^[A-Za-z_]\w*=", word):
            skip = False
            continue
        name = os.path.basename(word)
        if name in WRAPPERS:
            wrapped = True
        elif wrapped and word.startswith("-"):
            skip = word in ("-u", "-g")  # sudo -u utilisateur
        else:
            return name, words[i + 1 :]
    return "", []


def is_root_or_home(target: str) -> bool:
    path = target.replace("${HOME}", "~").replace("$HOME", "~")
    if path == HOME or path.startswith(HOME + "/"):
        path = "~" + path[len(HOME) :]
    if not path.startswith(("/", "~")):
        return False
    path = re.sub(r"/+", "/", path)
    return re.sub(r"(/\*|\*|/\.|/)+$", "", path) in ("", "~")


def check_rm(args: list[str]) -> str | None:
    flags = [a for a in args if a.startswith("-")]
    recursive = any(f == "--recursive" or (not f.startswith("--") and set("rR") & set(f)) for f in flags)
    if "--no-preserve-root" in flags or (recursive and any(is_root_or_home(a) for a in args if a not in flags)):
        return "suppression récursive de la racine ou du dossier personnel"
    return None


def check_git(args: list[str]) -> str | None:
    i = 0
    while i < len(args) and args[i].startswith("-"):  # options globales avant la sous-commande
        i += 2 if args[i] in ("-C", "-c") else 1
    sub, rest = (args[i], args[i + 1 :]) if i < len(args) else ("", [])
    if sub == "reset" and "--hard" in rest:
        return "git reset --hard efface les modifications non commitées"
    forced = any(a.startswith(("--force", "+")) or re.match(r"^-[a-zA-Z]*f", a) for a in rest)
    if sub == "push" and forced:
        return "git push forcé : réécrit l'historique distant"
    return None


def is_secret(word: str) -> bool:
    name = os.path.basename(word.split("=")[-1])
    return bool(SECRET_FILE.match(name)) and name != ".env.example"


def inspect(command: str, depth: int = 0):
    """Rend des couples (décision, raison)."""
    for words in segments(command):
        name, args = program(words)
        if name == "rm" and (reason := check_rm(args)):
            yield "deny", reason
        elif name == "git" and (reason := check_git(args)):
            yield "ask", reason
        # Tout mot qui désigne un .env compte (argument, redirection, --env-file=.env).
        if any(is_secret(w) for w in words):
            yield "ask", "accès à un fichier .env (secrets)"
        if depth < 3 and (name in SHELLS or name == "eval"):
            inner = args if name == "eval" else [args[i + 1] for i, a in enumerate(args[:-1]) if re.match(r"^-\w*c$", a)]
            if inner:
                yield from inspect(" ".join(inner), depth + 1)


def main() -> None:
    try:
        command = json.load(sys.stdin)["tool_input"]["command"]
    except (ValueError, KeyError, TypeError):
        return  # entrée inattendue : ne rien bloquer
    found = list(inspect(command)) if isinstance(command, str) else []
    if not found:
        return
    decision, reason = next((f for f in found if f[0] == "deny"), found[0])
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "permissionDecision": decision,
        "permissionDecisionReason": f"raphael-core : {reason}.",
    }}, ensure_ascii=False))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Tests de cockpit.sh sans tmux réel : Ctrl+C dans un volet, et un nom de session par projet."""
import os
import signal
import subprocess
import tempfile
import time
from pathlib import Path

SCRIPT = str(Path(__file__).resolve().parent / "cockpit.sh")


def stub(folder: Path, name: str, body: str) -> None:
    (folder / name).write_text(f"#!/bin/sh\n{body}\n")
    (folder / name).chmod(0o755)


def interrupt_pane(tmp: Path, pane: str) -> str:
    """Lance un volet, envoie Ctrl+C à tout son groupe de processus, rend la sortie."""
    env = {"PATH": f"{tmp}:/usr/bin:/bin", "SHELL": str(tmp / "myshell"), "HOME": str(tmp), "TERM": "dumb"}
    proc = subprocess.Popen(
        ["bash", SCRIPT, "--pane", pane], env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        text=True, start_new_session=True,
        preexec_fn=lambda: signal.signal(signal.SIGINT, signal.SIG_DFL),
    )
    time.sleep(1)
    os.killpg(proc.pid, signal.SIGINT)
    return proc.communicate(timeout=15)[0]


def session_name(tmp: Path, project: Path) -> str:
    log = tmp / "tmux.log"
    log.write_text("")
    env = {**os.environ, "PATH": f"{tmp}:{os.environ['PATH']}"}
    subprocess.run(["bash", SCRIPT, str(project)], env=env, check=True, capture_output=True)
    words = next(line for line in log.read_text().splitlines() if line.startswith("new-session")).split()
    return words[words.index("-s") + 1]


with tempfile.TemporaryDirectory() as folder:
    tmp = Path(folder)
    stub(tmp, "myshell", "echo SHELL-OUVERT")
    stub(tmp, "lazygit", "exec sleep 30")
    stub(tmp, "ccusage", "echo bloc")  # le volet monitor attend ensuite dans sleep
    stub(tmp, "tmux", f'[ "$1" = has-session ] && exit 1\necho "$@" >> "{tmp}/tmux.log"\necho %1')
    for pane in ("lazygit", "monitor"):
        assert "SHELL-OUVERT" in interrupt_pane(tmp, pane), f"volet {pane} fermé par Ctrl+C"
        print(f"  PASS Ctrl+C dans le volet {pane} : outil arrêté, shell repris")

    a, b = tmp / "a" / "mon projet.web", tmp / "b" / "mon projet.web"
    a.mkdir(parents=True)
    b.mkdir(parents=True)
    names = [session_name(tmp, a), session_name(tmp, b), session_name(tmp, a)]
    assert names[0] != names[1] and names[0] == names[2], names
    assert all(n.startswith("claude-mon-projet-web-") and "." not in n and ":" not in n for n in names), names
    print(f"  PASS une session par chemin : {names[0]} / {names[1]}")
print("test-cockpit : OK")

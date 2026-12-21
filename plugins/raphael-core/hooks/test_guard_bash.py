#!/usr/bin/env python3
"""Tests de guard_bash.py : python3 plugins/raphael-core/hooks/test_guard_bash.py"""
import json
import subprocess
import sys
import unittest
from pathlib import Path

HOOK = Path(__file__).with_name("guard_bash.py")

DENY = [
    "rm -rf /", "rm -rf /*", "rm -rf ~", "rm -rf ~/", "rm -fr $HOME", 'rm -rf "${HOME}/"*',
    "sudo rm -rf /", "sudo -n rm -r -f /", "rm --recursive --force ~", "/bin/rm -Rf /",
    "cd /tmp && rm -rf /", "echo ok\nrm -rf ~", "bash -c 'rm -rf /'", "FOO=1 rm -rf /",
    "true; then_x=1; rm -rf //", "rm -rf --no-preserve-root /x", "sudo -u root rm -rf /",
]
ASK = [
    "git push --force", "git push -f origin main", "git push origin +main",
    "git push --force-with-lease", "git -C /repo push -fu origin x", "git reset --hard",
    "git reset --hard HEAD~1", "ls && git reset --hard", "cat .env", "cat ./config/.env.local",
    "echo A=1 > .env", "echo A=1 >>.env.production", "cp .env /tmp/x", "source .env",
    "docker run --env-file=.env img", "echo $(cat .env)", "cat .env*", "sh -c 'cat .env'",
    "# l'apostrophe ne doit rien masquer\ngit reset --hard",
]
ALLOW = [
    "ls -la", "rm -rf *", "rm -rf ./*", "rm -rf node_modules", "rm -rf /tmp/build", "rm -rf ~/projet/dist", "rm fichier",
    "git push", "git push -u origin feat/x", "git reset HEAD fichier", "cat .env.example",
    "cp .env.example docs/", "uv run python -m venv .venv", "git commit -m 'interdit: rm -rf /'",
    "git commit -m 'docs: git reset --hard'", "echo 'rm -rf /'", "printenv", "",
]


def decide(command: str) -> str:
    payload = json.dumps({"tool_name": "Bash", "tool_input": {"command": command}})
    out = subprocess.run([sys.executable, str(HOOK)], input=payload, capture_output=True, text=True, check=True).stdout
    return json.loads(out)["hookSpecificOutput"]["permissionDecision"] if out else "allow"


class GuardBash(unittest.TestCase):
    def check(self, commands: list[str], expected: str) -> None:
        for command in commands:
            with self.subTest(command=command):
                self.assertEqual(decide(command), expected)

    def test_deny(self) -> None:
        self.check(DENY, "deny")

    def test_ask(self) -> None:
        self.check(ASK, "ask")

    def test_allow(self) -> None:
        self.check(ALLOW, "allow")

    def test_deny_wins_over_ask(self) -> None:
        self.check(["cat .env; rm -rf /"], "deny")

    def test_bad_input_is_silent(self) -> None:
        for raw in ("", "pas du json", "{}", '{"tool_input": null}', "[]"):
            with self.subTest(raw=raw):
                r = subprocess.run([sys.executable, str(HOOK)], input=raw, capture_output=True, text=True, check=False)
                self.assertEqual((r.returncode, r.stdout, r.stderr), (0, "", ""))


if __name__ == "__main__":
    unittest.main()

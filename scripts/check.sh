#!/bin/bash
# Contrôles à passer avant une PR. Ubuntu, clone neuf, local / cloud / CI. Rapide : le lent va en CI.
cd "$(dirname "$0")/.." || exit 2
fail=()
run() { local n="$1"; shift; echo "== $n"; "$@" || fail+=("$n"); }
# Reprend la CI (job linux) : mêmes commandes, sans réseau ni installation.
run "validate.py" python3 scripts/validate.py
run "bash -n" bash -c 'for f in scripts/*.sh; do bash -n "$f" || exit 1; done'
if command -v shellcheck >/dev/null; then run "shellcheck" shellcheck -S warning scripts/*.sh; else echo "(shellcheck absent : laissé à la CI)"; fi
if command -v gitleaks >/dev/null; then run "gitleaks" gitleaks git --redact .; else echo "(gitleaks absent : laissé à la CI)"; fi
if [ ${#fail[@]} -gt 0 ]; then echo "Échecs : ${fail[*]}"; exit 1; fi
echo "Tous les contrôles passent"

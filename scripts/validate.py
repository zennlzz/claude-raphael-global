#!/usr/bin/env python3
"""Validations du dépôt, communes au conteneur et à la CI. Code de sortie 0 seulement sans erreur."""
import json
import re
import sys
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKIP_DIRS = {".git", "node_modules", ".venv"}
TEXT_EXT = {".md", ".json", ".toml", ".yaml", ".yml", ".sh", ".ps1", ".py", ".js", ".ts", ".html", ".txt", ""}
ARCHETYPES = ["python-app", "web-fullstack", "data-ml", "blank"]
PRESETS = ["global", "project-base", "project-web", "project-data", "project-excel"]
SKILLS = ["spec-avant-code", "orchestration-agents", "handoff-inter-ia", "debug-systematique",
          "test-ui-playwright", "qualite-et-securite", "os-ingenierie", "prompt-master"]

# Politique d'exclusion : aucun fichier ne cite l'outil exclu (expression construite pour ne pas se détecter).
EXCLUDED_TOOL = re.compile("c[o]dex", re.I)
BUSINESS = re.compile(
    r"\bgdm\b|suivi_omni|storereport|magasin|r[ée]assort|bi digital|4-5-4|etl-supply|audit-excel-ooxml|excel-previsions",
    re.I,
)
BUSINESS_ALLOW = {"scripts/validate.py"}

errors: list[str] = []


def err(msg: str) -> None:
    errors.append(msg)


def files():
    for p in sorted(ROOT.rglob("*")):
        if p.is_file() and not (set(p.relative_to(ROOT).parts) & SKIP_DIRS):
            yield p


def rel(p: Path) -> str:
    return p.relative_to(ROOT).as_posix()


def check_syntax() -> None:
    for p in files():
        try:
            if p.suffix == ".json":
                json.loads(p.read_text(encoding="utf-8"))
            elif p.suffix == ".toml":
                tomllib.loads(p.read_text(encoding="utf-8"))
            elif p.suffix in (".yml", ".yaml"):
                import yaml  # absent : l'étape est signalée, pas silencieuse

                yaml.safe_load(p.read_text(encoding="utf-8"))
        except ImportError:
            err(f"PyYAML absent : YAML non validé ({rel(p)}) ; pip install pyyaml")
        except Exception as e:  # noqa: BLE001
            err(f"syntaxe invalide {rel(p)} : {e}")
    for p in files():
        if p.suffix == ".json" and p.read_bytes().startswith(b"\xef\xbb\xbf"):
            err(f"BOM UTF-8 interdit : {rel(p)}")


def check_encoding() -> None:
    for p in files():
        if p.suffix not in (".json", ".yaml", ".yml", ".toml", ".md", ".sh", ".ps1"):
            continue
        raw = p.read_bytes()
        if raw.startswith(b"\xef\xbb\xbf") and p.suffix != ".json":  # JSON : déjà signalé
            err(f"BOM UTF-8 interdit : {rel(p)}")
        if b"\r\n" in raw:
            err(f"fins de ligne CRLF : {rel(p)}")


def check_frontmatter() -> None:
    for name in SKILLS:
        f = ROOT / "skills" / name / "SKILL.md"
        if not f.exists():
            err(f"skill manquant : {name}")
            continue
        m = re.match(r"---\nname: (.+)\ndescription: (.+)\n---\n", f.read_text(encoding="utf-8"))
        if not m:
            err(f"frontmatter invalide : {rel(f)}")
        elif m.group(1).strip() != name:
            err(f"name du frontmatter différent du dossier : {rel(f)}")
    for d in sorted((ROOT / "skills").iterdir()):
        if d.is_dir() and d.name not in SKILLS:
            err(f"skill non déclaré dans validate.py : {d.name}")


def check_policies() -> None:
    for p in files():
        if p.suffix not in TEXT_EXT:
            continue
        r = rel(p)
        try:
            text = p.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        if EXCLUDED_TOOL.search(text):
            err(f"outil exclu cité : {r}")
        if r not in BUSINESS_ALLOW and BUSINESS.search(text):
            err(f"couplage métier : {r} ({BUSINESS.search(text).group(0)})")


def check_structure() -> None:
    for a in ARCHETYPES:
        if not (ROOT / "templates" / a).is_dir():
            err(f"archétype manquant : templates/{a}")
    for pr in PRESETS:
        if not (ROOT / "mcp" / f"{pr}.mcp.json").exists():
            err(f"preset MCP manquant : mcp/{pr}.mcp.json")
    for s in ("init-project.sh", "init-project.ps1", "cockpit.sh", "cockpit.ps1", "bootstrap-host.sh", "bootstrap-host.ps1"):
        if not (ROOT / "scripts" / s).exists():
            err(f"script manquant : scripts/{s}")
    for s in ("init-project.sh", "init-project.ps1"):
        text = (ROOT / "scripts" / s).read_text(encoding="utf-8")
        for a in ARCHETYPES:
            if a not in text:
                err(f"scripts/{s} ne cite pas l'archétype {a}")
        for pr in ("project-base", "project-web", "project-data"):
            if pr not in text:
                err(f"scripts/{s} ne cite pas le preset {pr}")
    if len((ROOT / "CLAUDE.md").read_text(encoding="utf-8").splitlines()) >= 90:
        err("CLAUDE.md : 90 lignes ou plus")
    cfg = json.loads((ROOT / "config" / "core.json").read_text(encoding="utf-8"))
    for pl in cfg["enabledPlugins"]:
        if "@" not in pl or pl.split("@")[1] not in cfg["marketplaces"]:
            err(f"plugin sans marketplace déclaré dans config/core.json : {pl}")


def check_pins() -> None:
    for p in files():
        r = rel(p)
        if (r.startswith("mcp/") or (r.startswith("scripts/") and p.suffix == ".sh")) and "@latest" in p.read_text(encoding="utf-8"):
            err(f"version non figée (@latest) : {r}")
    cfg = json.loads((ROOT / "config" / "core.json").read_text(encoding="utf-8"))
    pins = {x.split("@")[0] if not x.startswith("@") else x.rsplit("@", 1)[0]: x.rsplit("@", 1)[1] for x in cfg["npmGlobal"]}
    if f"ccusage@{pins['ccusage']}" not in (ROOT / "scripts" / "cockpit.sh").read_text(encoding="utf-8"):
        err("scripts/cockpit.sh : version de ccusage différente de config/core.json")
    precommit = next(x.split("==")[1] for x in cfg["uvTools"] if x.startswith("pre-commit=="))
    if f"pre-commit=={precommit}" not in (ROOT / "scripts" / "init-project.sh").read_text(encoding="utf-8"):
        err("scripts/init-project.sh : version de pre-commit différente de config/core.json")


def check_tooling() -> None:
    cfg = json.loads((ROOT / "config" / "core.json").read_text(encoding="utf-8"))
    for tool in ("just", "git-delta", "ast-grep", "actionlint"):
        if tool not in cfg["brew"]:
            err(f"config/core.json : outil absent de brew : {tool}")
    if not any(re.fullmatch(r"repomix@\d+\.\d+\.\d+", x) for x in cfg["npmGlobal"]):
        err("config/core.json : repomix absent ou version non exacte")
    mise = cfg.get("mise", {})
    sums = mise.get("sha256", {})
    if not re.fullmatch(r"\d+\.\d+\.\d+", mise.get("version", "")) or set(sums) != {
        "macos-arm64", "macos-x64", "linux-arm64", "linux-x64"
    } or not all(re.fullmatch(r"[0-9a-f]{64}", h) for h in sums.values()):
        err("config/core.json : mise sans version exacte ou sans les 4 empreintes SHA-256")
    toml = ROOT / "templates" / "web-fullstack" / "mise.toml"
    if not toml.exists() or tomllib.loads(toml.read_text(encoding="utf-8")).get("tools", {}).get("node") != "22":
        err('templates/web-fullstack/mise.toml : node = "22" attendu')
    for a in ("python-app", "data-ml", "web-fullstack"):
        just = ROOT / "templates" / a / "justfile"
        text = just.read_text(encoding="utf-8") if just.exists() else ""
        for recipe in ("check", "lint", "test"):
            if not re.search(rf"^{recipe}:", text, re.M):
                err(f"templates/{a}/justfile : recette absente : {recipe}")


def check_paths() -> None:
    pat = re.compile(r"(?<![\w/.-])(mcp|templates|skills|scripts|config)/([A-Za-z0-9_.][A-Za-z0-9_./-]*)")
    for p in files():
        if p.suffix not in (".md", ".sh", ".ps1", ".yml", ".json") or rel(p).startswith("plugins/"):
            continue
        text = p.read_text(encoding="utf-8")
        for m in pat.finditer(text):
            if text[m.end():m.end() + 1] in ("*", "{", "<", "["):  # motif ou liste, pas un chemin
                continue
            target = (m.group(1) + "/" + m.group(2)).rstrip(".,;:)`'\"")
            target = target.replace("\\", "/")
            if "$" in target or "__" in target or target.endswith("/"):
                continue
            if not (ROOT / target).exists() and "*" not in target:
                err(f"chemin inexistant : {target} (cité dans {rel(p)})")


def main() -> int:
    check_syntax()
    check_encoding()
    check_frontmatter()
    check_policies()
    check_structure()
    check_pins()
    check_tooling()
    check_paths()
    for e in errors:
        print("ECHEC", e)
    print(f"validate.py : {len(errors)} erreur(s)")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())

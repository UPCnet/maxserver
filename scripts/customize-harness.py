#!/usr/bin/env python3
"""Personalitza un projecte copiat des del template harness."""

from __future__ import annotations

import argparse
import json
import re
import sys
from datetime import date
from pathlib import Path

CORE_AGENTS = [
    "leader",
    "architect",
    "product-owner",
    "explorer",
    "implementer",
    "guard",
    "reviewer",
]
OPTIONAL_AGENTS = ["ui-interpreter", "lead-designer", "accessibility"]
VALID_PACKAGE = re.compile(r"^[a-z][a-z0-9_-]*$")


def slugify(name: str) -> str:
    s = name.strip().lower()
    s = re.sub(r"[^a-z0-9]+", "-", s)
    return s.strip("-") or "project"


def parse_packages(raw: str) -> list[str]:
    if not raw.strip():
        return []
    parts = [p.strip().lower() for p in re.split(r"[,;\s]+", raw) if p.strip()]
    seen: set[str] = set()
    out: list[str] = []
    for p in parts:
        if p in seen:
            continue
        if not VALID_PACKAGE.match(p):
            print(f"Invalid package name: {p!r} (use lowercase, e.g. api, web)", file=sys.stderr)
            sys.exit(1)
        seen.add(p)
        out.append(p)
    return out


def detect_layout(packages: list[str]) -> str:
    if not packages:
        return "pending"
    if len(packages) <= 1:
        return "unified"
    return "multi-submodules"


def package_roots(packages: list[str], layout: str) -> dict[str, str]:
    return {pkg: pkg for pkg in packages}


def remove_optional_agents(root: Path, enabled: dict[str, bool]) -> None:
    import shutil

    agents_dir = root / ".cursor" / "agents"
    for agent in OPTIONAL_AGENTS:
        if not enabled.get(agent, False):
            agent_file = agents_dir / f"{agent}.md"
            if agent_file.exists():
                agent_file.unlink()

    agents_skill_root = root / ".agents" / "skills"
    if agents_skill_root.exists():
        if not enabled.get("accessibility", False):
            a11y_skill = agents_skill_root / "accessibility"
            if a11y_skill.exists():
                shutil.rmtree(a11y_skill)
        if not enabled.get("lead-designer", False):
            for name in ("impeccable", "ui-ux-pro-max"):
                skill_dir = agents_skill_root / name
                if skill_dir.exists():
                    shutil.rmtree(skill_dir)
        if agents_skill_root.exists() and not any(agents_skill_root.iterdir()):
            shutil.rmtree(root / ".agents")

    if not enabled.get("ui-interpreter", False):
        for rel in (
            "docs/ui-spec.md",
            "specs/_TEMPLATE/ui-spec.md",
            "scripts/install-design-skills.sh",
        ):
            p = root / rel
            if p.exists():
                p.unlink()


# Fitxers específics de cada mode. La generació els poda perquè cada projecte
# només contingui el que el seu mode necessita (font de veritat: aquesta llista).
BROWNFIELD_ONLY = [
    "init-brownfield.sh",
    "scripts/harness-baseline.py",
    "scripts/harness-metrics.example.json",
    "specs/_TEMPLATE/BASELINE.md",
    "specs/_TEMPLATE/fix-spec.md",
    "recursos/HARNESS-BROWNFIELD.md",
]
GREENFIELD_ONLY = [
    "scripts/apply-packages.sh",
    "scripts/scaffold-submodule.sh",
    "progress/TEMPLATE_PACKAGES_PROPOSAL.json",
]


def prune_mode_files(root: Path, mode: str) -> list[str]:
    """Esborra de la còpia generada els fitxers que no toquen al mode."""
    to_remove = BROWNFIELD_ONLY if mode == "greenfield" else GREENFIELD_ONLY
    removed: list[str] = []
    for rel in to_remove:
        p = root / rel
        if p.exists():
            p.unlink()
            removed.append(rel)
    # Neteja recursos/ si ha quedat buit (greenfield sense brownfield doc ni presentacions)
    recursos = root / "recursos"
    if recursos.is_dir() and not any(recursos.iterdir()):
        recursos.rmdir()
    return removed


def write_harness_config(
    root: Path,
    project: str,
    enabled: dict[str, bool],
    *,
    layout: str,
    packages: list[str],
    package_roots_map: dict[str, str],
    submodule_urls: dict[str, str],
    git_remote: str | None = None,
    mode: str = "greenfield",
) -> None:
    harness_dir = root / ".harness"
    harness_dir.mkdir(exist_ok=True)
    enabled_list = CORE_AGENTS.copy()
    for agent in OPTIONAL_AGENTS:
        if enabled.get(agent):
            enabled_list.append(agent)

    submodules: dict[str, dict[str, str | None]] = {}
    if layout == "multi-submodules":
        for pkg in packages:
            submodules[pkg] = {
                "path": package_roots_map[pkg],
                "url": submodule_urls.get(pkg) or None,
            }

    config = {
        "project": project,
        "template": "harness",
        "mode": mode,
        "layout": layout,
        "packages": packages,
        "packageRoots": package_roots_map,
        "gitRemote": git_remote or None,
        "submodules": submodules if layout == "multi-submodules" else {},
    }
    if mode == "brownfield":
        config["baseline"] = ".harness/baseline.json"
        config["metrics"] = ".harness/metrics.json"
    config["agents"] = {
        "core": CORE_AGENTS,
        "optional": {
            "design": enabled.get("design", False),
            **{k: enabled.get(k, False) for k in OPTIONAL_AGENTS},
        },
        "enabled": enabled_list,
    }
    config["created"] = date.today().isoformat()
    (harness_dir / "config.json").write_text(
        json.dumps(config, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )


def write_gitmodules(root: Path, packages: list[str], submodule_urls: dict[str, str]) -> None:
    if not packages:
        return
    lines: list[str] = []
    for pkg in packages:
        url = submodule_urls.get(pkg) or f"PLACEHOLDER_{pkg.upper()}_URL"
        lines.append(f'[submodule "{pkg}"]')
        lines.append(f"\tpath = {pkg}")
        lines.append(f"\turl = {url}")
        lines.append("")
    (root / ".gitmodules").write_text("\n".join(lines), encoding="utf-8")


def scaffold_package_dirs(root: Path, packages: list[str], layout: str) -> None:
    for pkg in packages:
        pkg_dir = root / pkg
        pkg_dir.mkdir(parents=True, exist_ok=True)
        gitkeep = pkg_dir / ".gitkeep"
        if not any(pkg_dir.iterdir()):
            gitkeep.write_text("", encoding="utf-8")
        readme = pkg_dir / "README.md"
        if layout == "multi-submodules":
            readme.write_text(
                f"# {pkg}\n\n"
                f"Submòdul git del projecte harness (capa `{pkg}`).\n\n"
                f"Enllaçar el repo remot:\n\n"
                f"```bash\n"
                f"cd ..\n"
                f"./scripts/scaffold-submodule.sh {pkg} git@github.com:ORG/{pkg}.git\n"
                f"```\n",
                encoding="utf-8",
            )
        else:
            readme.write_text(
                f"# {pkg}\n\n"
                f"Capa de codi `{pkg}` (mateix repositori que l'arnés a l'arrel).\n\n"
                f"Scaffold amb l'eina del stack i afegeix `./init.sh`.\n",
                encoding="utf-8",
            )


def write_project_rule(
    root: Path,
    project: str,
    enabled: dict[str, bool],
    *,
    layout: str,
    packages: list[str],
) -> None:
    design = enabled.get("design", False)

    design_block = (
        "- **Agents de disseny** ACTIUS: `lead-designer`, `ui-interpreter`, `accessibility`.\n"
        "  Skills externes: `./scripts/install-design-skills.sh` (Impeccable + UI UX Pro Max).\n"
        "  El `leader` delega UI/UX només al `lead-designer`."
        if design
        else "- **Agents de disseny** DESACTIVATS: sense pipeline visual ni auditories A0/D0;\n"
        "  l'`architect` documenta UI al `spec.md`."
    )

    if layout == "multi-submodules":
        layout_block = (
            f"- **Layout:** `multi-submodules` — arrel = arnés; cada capa = submòdul git "
            f"({', '.join(packages)}).\n"
            f"- Clone: `git clone --recurse-submodules <url>`\n"
            f"- Tancar feature: commit al submòdul + bump del pointer a l'arrel."
        )
    elif layout == "unified" and packages:
        layout_block = (
            f"- **Layout:** `unified` — un sol repositori git; capa `{packages[0]}` a "
            f"`{packages[0]}/` (sense submòdul)."
        )
    else:
        layout_block = (
            "- **Layout:** pendent — defineix capes a «define el spec del proyecto»."
        )

    packages_line = (
        f"`{', '.join(packages)}` (aplicades amb `apply-packages.sh`)."
        if packages
        else "pendents — l'`architect` proposa capes al spec; l'humà aprova amb `./scripts/apply-packages.sh --from-proposal`."
    )

    content = f"""---
description: Config del projecte {project}
alwaysApply: true
---

# Projecte: {project}

Generat per `create-project.sh`. Detall: `.harness/config.json`.

## Layout del repositori

{layout_block}

## Capas de código

{packages_line}

L'`architect` completa stacks i roadmap a `specs/PROJECT.md` i `docs/architecture.md`.

## Agents

### Core
leader, architect, product-owner, explorer, implementer, guard, reviewer

### Opcionals
{design_block}

## Primer paso

Cursor Agent → «define el spec del proyecto»
"""
    (root / ".cursor" / "rules" / "harness-project.mdc").write_text(
        content, encoding="utf-8"
    )


def patch_feature_list(root: Path, project: str, packages: list[str]) -> None:
    path = root / "feature_list.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    data["project"] = project
    if packages:
        data["packages"] = packages
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def write_project_readme(
    root: Path,
    project: str,
    *,
    layout: str,
    packages: list[str],
) -> None:
    if layout == "multi-submodules":
        layout_note = (
            f"**Layout multi-submodules:** arnés a l'arrel + submòduls git "
            f"({', '.join(packages)}). "
            f"Clone amb `git clone --recurse-submodules`."
        )
    elif layout == "unified" and packages:
        layout_note = (
            f"**Layout unified:** un sol repo; codi a `{packages[0]}/` junt amb l'arnés."
        )
    else:
        layout_note = "Defineix capes amb «define el spec del proyecto»."

    (root / "README.md").write_text(
        f"""# {project}

Proyecto **spec-first** con arnés Harness (Cursor Agent + `./init.sh`).

{layout_note}

## Primer paso

1. Abre en Cursor Agent.
2. «define el spec del proyecto» → stacks, diagrama, roadmap.
3. Ver [`GUIA-ARRANQUE.md`](./GUIA-ARRANQUE.md) y [`docs/HARNESS.md`](./docs/HARNESS.md).
""",
        encoding="utf-8",
    )


def replace_project_name(root: Path, project: str) -> None:
    for rel in ("feature_list.json", "CURSOR.md"):
        path = root / rel
        if path.exists():
            text = path.read_text(encoding="utf-8")
            text = text.replace("mi-proyecto", project)
            path.write_text(text, encoding="utf-8")


def parse_submodule_urls(raw: str | None, packages: list[str]) -> dict[str, str]:
    if not raw:
        return {}
    urls: dict[str, str] = {}
    for part in raw.split(","):
        part = part.strip()
        if not part:
            continue
        if "=" not in part:
            print(f"Invalid submodule URL entry: {part!r} (use pkg=url)", file=sys.stderr)
            sys.exit(1)
        pkg, url = part.split("=", 1)
        pkg = pkg.strip().lower()
        url = url.strip()
        if pkg not in packages:
            print(f"URL for unknown package {pkg!r}", file=sys.stderr)
            sys.exit(1)
        urls[pkg] = url
    return urls


def load_harness_config(root: Path) -> dict:
    path = root / ".harness" / "config.json"
    if not path.exists():
        print(f"Missing {path}", file=sys.stderr)
        sys.exit(1)
    return json.loads(path.read_text(encoding="utf-8"))


def packages_already_applied(config: dict) -> bool:
    layout = config.get("layout") or "pending"
    packages = config.get("packages") or []
    return bool(packages) and layout not in ("pending", "")


def merge_mvp_features(feature_list: dict, mvp_features: list[dict]) -> None:
    if not mvp_features:
        return
    existing_ids = {f.get("id") for f in feature_list.get("features", [])}
    for feat in mvp_features:
        feat_id = feat.get("id")
        if feat_id in existing_ids:
            continue
        feature_list.setdefault("features", []).append(feat)
        existing_ids.add(feat_id)


def apply_packages_to_project(
    root: Path,
    packages: list[str],
    *,
    layout: str = "auto",
    submodule_urls: dict[str, str] | None = None,
    proposal_path: Path | None = None,
) -> dict:
    """Aplica capes físiques i sincronitza config després de l'aprovació humana."""
    root = root.resolve()
    config = load_harness_config(root)
    project = config.get("project") or "project"

    if packages_already_applied(config):
        print(
            "Packages already applied. Use --force only if you know you are replacing layers.",
            file=sys.stderr,
        )
        sys.exit(1)

    resolved_layout = layout if layout != "auto" else detect_layout(packages)
    if resolved_layout == "pending":
        print("At least one package is required.", file=sys.stderr)
        sys.exit(1)
    if resolved_layout == "multi-submodules" and len(packages) < 2:
        print("multi-submodules requires at least 2 packages.", file=sys.stderr)
        sys.exit(1)
    if resolved_layout == "unified" and len(packages) > 1:
        print("unified allows at most 1 package.", file=sys.stderr)
        sys.exit(1)

    urls = submodule_urls or {}
    roots_map = package_roots(packages, resolved_layout)

    mvp_features: list[dict] = []
    if proposal_path and proposal_path.exists():
        proposal = json.loads(proposal_path.read_text(encoding="utf-8"))
        mvp_features = proposal.get("mvp_features") or []

    patch_feature_list(root, project, packages)
    fl_path = root / "feature_list.json"
    fl_data = json.loads(fl_path.read_text(encoding="utf-8"))
    merge_mvp_features(fl_data, mvp_features)
    fl_path.write_text(json.dumps(fl_data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    enabled = {
        "design": config.get("agents", {}).get("optional", {}).get("design", False),
        "ui-interpreter": "ui-interpreter" in (config.get("agents", {}).get("enabled") or []),
        "lead-designer": "lead-designer" in (config.get("agents", {}).get("enabled") or []),
        "accessibility": "accessibility" in (config.get("agents", {}).get("enabled") or []),
    }
    enabled["design"] = any(
        enabled.get(k) for k in ("ui-interpreter", "lead-designer", "accessibility")
    )

    write_harness_config(
        root,
        project,
        enabled,
        layout=resolved_layout,
        packages=packages,
        package_roots_map=roots_map,
        submodule_urls=urls,
        git_remote=config.get("gitRemote"),
    )
    write_project_readme(root, project, layout=resolved_layout, packages=packages)
    write_project_rule(root, project, enabled, layout=resolved_layout, packages=packages)
    scaffold_package_dirs(root, packages, resolved_layout)
    if resolved_layout == "multi-submodules":
        write_gitmodules(root, packages, urls)

    if proposal_path and proposal_path.exists():
        proposal = json.loads(proposal_path.read_text(encoding="utf-8"))
        proposal["status"] = "applied"
        proposal["applied_at"] = date.today().isoformat()
        proposal["layout"] = resolved_layout
        proposal_path.write_text(json.dumps(proposal, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    return {
        "project": project,
        "layout": resolved_layout,
        "packages": packages,
        "submodule_urls": urls,
    }


def apply_packages_main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Apply code layers after architect proposal and human approval",
    )
    parser.add_argument(
        "packages",
        nargs="?",
        default="",
        help="Comma-separated package names (e.g. api,admin). Omit with --from-proposal.",
    )
    parser.add_argument("--root", type=Path, default=Path.cwd())
    parser.add_argument(
        "--from-proposal",
        action="store_true",
        help="Read packages from progress/packages_proposal.json",
    )
    parser.add_argument(
        "--layout",
        choices=("auto", "unified", "multi-submodules"),
        default="auto",
    )
    parser.add_argument(
        "--submodule-urls",
        default="",
        help="Optional pkg=url pairs (e.g. api=git@github.com:org/api.git)",
    )
    parser.add_argument(
        "--force",
        action="store_true",
        help="Re-apply even if packages were already set (advanced)",
    )
    args = parser.parse_args(argv)

    root = args.root.resolve()
    proposal_path = root / "progress" / "packages_proposal.json"

    if args.force:
        config_path = root / ".harness" / "config.json"
        if config_path.exists():
            cfg = json.loads(config_path.read_text(encoding="utf-8"))
            cfg["packages"] = []
            cfg["layout"] = "pending"
            config_path.write_text(json.dumps(cfg, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    packages: list[str] = []
    layout = args.layout
    urls: dict[str, str] = {}

    if args.from_proposal:
        if not proposal_path.exists():
            print(f"Missing proposal: {proposal_path}", file=sys.stderr)
            return 1
        proposal = json.loads(proposal_path.read_text(encoding="utf-8"))
        if proposal.get("status") == "applied":
            print("Proposal already applied.", file=sys.stderr)
            return 1
        packages = parse_packages(",".join(proposal.get("packages") or []))
        if proposal.get("layout") and proposal["layout"] != "auto":
            layout = proposal["layout"]
        raw_urls = proposal.get("submodule_urls") or {}
        if isinstance(raw_urls, dict):
            urls = {k: v for k, v in raw_urls.items() if v}
    else:
        packages = parse_packages(args.packages)

    if not packages:
        print("No packages specified. Use api,web or --from-proposal.", file=sys.stderr)
        return 1

    cli_urls = parse_submodule_urls(args.submodule_urls or None, packages)
    urls = {**urls, **cli_urls}

    result = apply_packages_to_project(
        root,
        packages,
        layout=layout,
        submodule_urls=urls,
        proposal_path=proposal_path if args.from_proposal else None,
    )
    print(json.dumps(result, indent=2, ensure_ascii=False))
    if result["layout"] == "multi-submodules" and not urls:
        print(
            "\nSubmodules: link remotes with ./scripts/scaffold-submodule.sh <pkg> <url>",
            file=sys.stderr,
        )
    return 0


def write_brownfield_feature_list(root: Path, project: str, packages: list[str]) -> None:
    data = {
        "project": project,
        "description": (
            "Proyecto en producción adoptando el arnés (brownfield). Las capas = "
            "carpetas de código ya existentes. Ver docs/HARNESS-BROWNFIELD.md."
        ),
        "packages": packages,
        "rules": {
            "mode": "brownfield",
            "one_feature_at_a_time": True,
            "spec_before_implementation": True,
            "require_tests_to_close": True,
            "valid_status": ["pending", "spec_ready", "in_progress", "done", "blocked"],
            "valid_types": ["feat", "fix", "debt", "chore"],
            "ratchet": (
                "init.sh compara .harness/metrics.json con .harness/baseline.json; "
                "el código nuevo no puede empeorar el baseline (no-regresión)."
            ),
            "status_flow": (
                "pending -> spec_ready -> (humano aprueba) -> in_progress -> "
                "(audits + reviewer + ratchet) -> done"
            ),
        },
        "features": [
            {
                "id": 1,
                "name": "discovery_map",
                "type": "chore",
                "title": "Discovery: mapear el código existente (read-only)",
                "package": None,
                "description": (
                    "Fase 1: explorer(s) mapean módulos/dependencias; architect escribe "
                    "specs/PROJECT.md en modo inverso (estado actual + quarantena); "
                    "product-owner reconstruye specs/DOMAIN.md con reglas '(no validada)'."
                ),
                "spec": None,
                "acceptance": [
                    "progress/explore_*.md con el mapa de módulos y dependencias",
                    "specs/PROJECT.md describe el estado ACTUAL + sección Quarantena",
                    "specs/DOMAIN.md con reglas observadas marcadas '(no validada)'",
                ],
                "status": "pending",
            },
            {
                "id": 2,
                "name": "baseline_capture",
                "type": "chore",
                "title": "Baseline: registro de deuda + activar el gate ratchet",
                "package": None,
                "description": (
                    "Fase 1-2: guard/accessibility miden salud; se completa specs/BASELINE.md "
                    "y se publica .harness/metrics.json; ./scripts/harness-baseline.py capture "
                    "fija los umbrales y pasa el gate a 'ratchet'."
                ),
                "spec": None,
                "acceptance": [
                    "specs/BASELINE.md completo (cobertura, lint, seguridad, a11y, bugs, quarantena)",
                    ".harness/metrics.json publicado por la tooling/CI del proyecto",
                    ".harness/baseline.json en status 'ratchet' (./scripts/harness-baseline.py capture)",
                    "./init.sh verde",
                ],
                "status": "pending",
            },
        ],
    }
    (root / "feature_list.json").write_text(
        json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )


def write_brownfield_project_rule(
    root: Path, project: str, enabled: dict[str, bool], packages: list[str]
) -> None:
    design = enabled.get("design", False)
    design_block = (
        "- **Agents de disseny** ACTIUS (`lead-designer`, `ui-interpreter`, `accessibility`)."
        if design
        else "- **Agents de disseny** DESACTIVATS."
    )
    packages_line = (
        f"`{', '.join(packages)}` (carpetes de codi ja existents)."
        if packages
        else "codi a l'arrel del repo; gating de qualitat via **ratchet** (no per `<capa>/init.sh`)."
    )
    content = f"""---
description: Config del projecte {project} (mode brownfield)
alwaysApply: true
---

# Projecte: {project} · mode **brownfield**

Adoptat amb `adopt-harness.sh` sobre un repo en producció. Detall: `.harness/config.json`.
Metodologia completa: [`recursos/HARNESS-BROWNFIELD.md`](../../recursos/HARNESS-BROWNFIELD.md).

## Regles del mode brownfield

- **No-disrupció:** la governança és additiva; no es reescriu codi en bloc.
- **Layout:** `unified` — un sol repo git; el codi es queda on és (in-place).
- **Capes:** {packages_line}
- **Gate ratchet:** `init.sh` compara `.harness/metrics.json` amb `.harness/baseline.json`;
  el codi nou **no pot empitjorar** el baseline. Estrènyer: `./scripts/harness-baseline.py capture --tighten`.
- **Tipus de feina:** `feat` | `fix` | `debt` | `chore` (camp `type` a `feature_list.json`).
- **Tocar codi en quarantena** → test de caracterització + spec mínim abans de modificar.
{design_block}

## Primer paso

Cursor Agent → «mapea el proyecto existente» (Fase 1: discovery + baseline).
"""
    (root / ".cursor" / "rules" / "harness-project.mdc").write_text(
        content, encoding="utf-8"
    )


def seed_observe_baseline(root: Path) -> None:
    path = root / ".harness" / "baseline.json"
    if path.exists():
        return
    baseline = {
        "mode": "brownfield",
        "status": "observe",
        "captured_commit": None,
        "captured_at": None,
        "thresholds": {
            "coverage_min": None,
            "lint_max_warnings": None,
            "lint_max_errors": None,
            "security_max_high": None,
            "a11y_max_serious": None,
        },
        "known_bugs": [],
        "quarantine": [],
    }
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(baseline, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def copy_baseline_doc(root: Path) -> None:
    src = root / "specs" / "_TEMPLATE" / "BASELINE.md"
    dst = root / "specs" / "BASELINE.md"
    if src.is_file() and not dst.exists():
        dst.write_text(src.read_text(encoding="utf-8"), encoding="utf-8")


def adopt_main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Adopt the harness in-place into an existing production repo (brownfield)",
    )
    parser.add_argument("--root", required=True, type=Path, help="Existing repo root")
    parser.add_argument("--project", required=True)
    parser.add_argument(
        "--packages",
        default="",
        help="Existing code folders to track as packages (e.g. api,web). Empty = code at root.",
    )
    parser.add_argument(
        "--design",
        action=argparse.BooleanOptionalAction,
        default=False,
        help="Enable design agents (off by default for brownfield)",
    )
    args = parser.parse_args(argv)

    root = args.root.resolve()
    if not root.is_dir():
        print(f"Root not found: {root}", file=sys.stderr)
        return 1

    project = slugify(args.project)
    packages = parse_packages(args.packages)

    # Brownfield = in-place, un sol repo git → layout unified amb N packages permès.
    for pkg in packages:
        if not (root / pkg).is_dir():
            print(f"Warning: package folder '{pkg}/' does not exist yet in {root}", file=sys.stderr)

    roots_map = package_roots(packages, "unified")
    design = args.design
    enabled = {
        "design": design,
        "ui-interpreter": design,
        "lead-designer": design,
        "accessibility": design,
    }

    remove_optional_agents(root, enabled)
    write_harness_config(
        root,
        project,
        enabled,
        layout="unified",
        packages=packages,
        package_roots_map=roots_map,
        submodule_urls={},
        git_remote=None,
        mode="brownfield",
    )
    write_brownfield_feature_list(root, project, packages)
    write_brownfield_project_rule(root, project, enabled, packages)
    copy_baseline_doc(root)
    seed_observe_baseline(root)
    pruned = prune_mode_files(root, "brownfield")

    print(
        json.dumps(
            {
                "project": project,
                "mode": "brownfield",
                "layout": "unified",
                "packages": packages,
                "baseline": "observe",
                "pruned": pruned,
            },
            indent=2,
            ensure_ascii=False,
        )
    )
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Customize harness template copy")
    parser.add_argument("--root", required=True, type=Path)
    parser.add_argument("--project", required=True)
    parser.add_argument(
        "--packages",
        default="",
        help="Comma-separated package names (e.g. api,web,mobile)",
    )
    parser.add_argument(
        "--layout",
        choices=("auto", "unified", "multi-submodules"),
        default="auto",
        help="Repository layout (default: auto from package count)",
    )
    parser.add_argument(
        "--submodule-urls",
        default="",
        help="Optional pkg=url pairs for submodules (e.g. api=git@github.com:org/api.git)",
    )
    parser.add_argument(
        "--remote",
        default="",
        help="Git remote URL for harness repo (origin)",
    )
    parser.add_argument(
        "--design",
        action=argparse.BooleanOptionalAction,
        default=True,
        help="Enable design agents: lead-designer + ui-interpreter + accessibility",
    )
    args = parser.parse_args()

    root = args.root.resolve()
    if not root.is_dir():
        print(f"Root not found: {root}", file=sys.stderr)
        return 1

    project = slugify(args.project)
    packages = parse_packages(args.packages)
    layout = args.layout if args.layout != "auto" else detect_layout(packages)
    if not packages and layout == "auto":
        layout = "pending"

    if layout == "multi-submodules" and len(packages) < 2:
        print(
            "multi-submodules requires at least 2 packages; use unified for a single layer.",
            file=sys.stderr,
        )
        return 1
    if layout == "unified" and len(packages) > 1:
        print(
            "unified layout allows at most 1 package; use multi-submodules for several layers.",
            file=sys.stderr,
        )
        return 1
    if layout == "pending" and packages:
        layout = detect_layout(packages)

    submodule_urls = parse_submodule_urls(args.submodule_urls or None, packages)
    roots_map = package_roots(packages, layout)

    design = args.design
    enabled = {
        "design": design,
        "ui-interpreter": design,
        "lead-designer": design,
        "accessibility": design,
    }

    remove_optional_agents(root, enabled)
    patch_feature_list(root, project, packages)
    write_project_readme(root, project, layout=layout, packages=packages)
    replace_project_name(root, project)
    write_harness_config(
        root,
        project,
        enabled,
        layout=layout,
        packages=packages,
        package_roots_map=roots_map,
        submodule_urls=submodule_urls,
        git_remote=args.remote.strip() or None,
    )
    write_project_rule(root, project, enabled, layout=layout, packages=packages)

    if packages:
        scaffold_package_dirs(root, packages, layout)
        if layout == "multi-submodules":
            write_gitmodules(root, packages, submodule_urls)

    pruned = prune_mode_files(root, "greenfield")

    print(
        json.dumps(
            {
                "project": project,
                "layout": layout,
                "packages": packages,
                "agents": enabled,
                "pruned": pruned,
            },
            indent=2,
        )
    )
    return 0


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "apply-packages":
        raise SystemExit(apply_packages_main(sys.argv[2:]))
    if len(sys.argv) > 1 and sys.argv[1] == "adopt":
        raise SystemExit(adopt_main(sys.argv[2:]))
    raise SystemExit(main())

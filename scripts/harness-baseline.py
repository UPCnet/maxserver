#!/usr/bin/env python3
"""Baseline + ratchet del mode brownfield.

Gestiona `.harness/baseline.json` (llindars del gate) comparant-lo amb
`.harness/metrics.json` (mètriques actuals que publica el projecte).

Subcomandes:
  capture   Fixa els llindars del baseline a partir de metrics.json i posa
            l'estat a `ratchet` (Fase 2). Amb --tighten només mou els llindars
            en la direcció estricta (Fase 4): mai els afluixa.
  check     Compara metrics.json amb els llindars. Surt != 0 si s'ha empitjorat.
            En estat `observe` mai bloqueja (només informa).
  init      Crea un baseline.json buit en estat `observe` (l'usa adopt-harness).

Mètriques i direcció "millor":
  coverage          ↑  (min)   coverage_min
  lint_warnings     ↓  (max)   lint_max_warnings
  lint_errors       ↓  (max)   lint_max_errors
  security_high     ↓  (max)   security_max_high
  a11y_serious      ↓  (max)   a11y_max_serious

Un llindar `null` = mètrica no controlada encara → check l'ignora.
Veure recursos/HARNESS-BROWNFIELD.md (§6, §7, §9).
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
from datetime import date
from pathlib import Path

# metric_key -> (threshold_key, direction)  direction: "min" → metric>=thr, "max" → metric<=thr
METRICS = {
    "coverage": ("coverage_min", "min"),
    "lint_warnings": ("lint_max_warnings", "max"),
    "lint_errors": ("lint_max_errors", "max"),
    "security_high": ("security_max_high", "max"),
    "a11y_serious": ("a11y_max_serious", "max"),
}

GREEN, RED, YELLOW, CYAN, NC = (
    "\033[0;32m",
    "\033[0;31m",
    "\033[0;33m",
    "\033[0;36m",
    "\033[0m",
)


def ok(msg: str) -> None:
    print(f"{GREEN}[OK]{NC}    {msg}")


def warn(msg: str) -> None:
    print(f"{YELLOW}[WARN]{NC}  {msg}")


def fail(msg: str) -> None:
    print(f"{RED}[FAIL]{NC}  {msg}")


def info(msg: str) -> None:
    print(f"{CYAN}→{NC} {msg}")


def baseline_path(root: Path) -> Path:
    return root / ".harness" / "baseline.json"


def metrics_path(root: Path) -> Path:
    return root / ".harness" / "metrics.json"


def load_json(path: Path) -> dict | None:
    if not path.is_file():
        return None
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as e:
        fail(f"{path.name} no és JSON vàlid: {e}")
        sys.exit(2)


def git_head(root: Path) -> str:
    try:
        r = subprocess.run(
            ["git", "rev-parse", "--short", "HEAD"],
            cwd=root,
            capture_output=True,
            text=True,
            check=False,
        )
        return r.stdout.strip() or "unknown"
    except OSError:
        return "unknown"


def empty_baseline(root: Path) -> dict:
    return {
        "mode": "brownfield",
        "status": "observe",
        "captured_commit": None,
        "captured_at": None,
        "thresholds": {tk: None for tk, _ in METRICS.values()},
        "known_bugs": [],
        "quarantine": [],
    }


def cmd_init(root: Path, force: bool) -> int:
    path = baseline_path(root)
    if path.exists() and not force:
        warn(f"Ja existeix {path.relative_to(root)} — usa --force per reescriure")
        return 0
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(
        json.dumps(empty_baseline(root), indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )
    ok(f"Baseline creat en estat observe: {path.relative_to(root)}")
    info("Fase 1: completa specs/BASELINE.md i publica .harness/metrics.json")
    info("Fase 2: ./scripts/harness-baseline.py capture")
    return 0


def cmd_capture(root: Path, tighten: bool) -> int:
    base = load_json(baseline_path(root)) or empty_baseline(root)
    metrics = load_json(metrics_path(root))
    if metrics is None:
        fail(
            f"Falta {metrics_path(root).relative_to(root)} — el projecte ha de "
            "publicar mètriques (contracte: scripts/harness-metrics.example.json)"
        )
        return 2

    thresholds = base.setdefault("thresholds", {})
    changed = []
    for mkey, (tkey, direction) in METRICS.items():
        if mkey not in metrics or metrics[mkey] is None:
            continue
        new_val = metrics[mkey]
        cur = thresholds.get(tkey)
        if tighten and cur is not None:
            # Només mou en direcció estricta; mai afluixa.
            strict = new_val >= cur if direction == "min" else new_val <= cur
            if not strict:
                warn(
                    f"{tkey}: {new_val} afluixaria el llindar {cur} — ignorat "
                    f"(--tighten). Afluixar requereix edició manual aprovada."
                )
                continue
        if cur != new_val:
            changed.append(f"{tkey}: {cur} → {new_val}")
        thresholds[tkey] = new_val

    base["mode"] = "brownfield"
    base["status"] = "ratchet"
    base["captured_commit"] = git_head(root)
    base["captured_at"] = date.today().isoformat()

    baseline_path(root).write_text(
        json.dumps(base, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    ok(f"Baseline {'estret' if tighten else 'capturat'} (estat: ratchet)")
    for c in changed:
        info(c)
    if not changed:
        info("Sense canvis de llindar")
    return 0


def cmd_check(root: Path) -> int:
    base = load_json(baseline_path(root))
    if base is None:
        warn("No hi ha .harness/baseline.json — res a comprovar (executa adopt/init)")
        return 0

    status = base.get("status", "observe")
    metrics = load_json(metrics_path(root))

    if metrics is None:
        warn(
            "No hi ha .harness/metrics.json — el ratchet no es pot aplicar. "
            "Publica mètriques des de la teva tooling/CI (no bloqueja)."
        )
        return 0

    thresholds = base.get("thresholds", {})
    regressions = []
    checked = 0
    for mkey, (tkey, direction) in METRICS.items():
        thr = thresholds.get(tkey)
        if thr is None or mkey not in metrics or metrics[mkey] is None:
            continue
        checked += 1
        val = metrics[mkey]
        worse = val < thr if direction == "min" else val > thr
        if worse:
            arrow = ">=" if direction == "min" else "<="
            regressions.append(f"{mkey}={val} (esperat {arrow} {thr})")
        else:
            ok(f"{mkey}={val} ({'>=' if direction == 'min' else '<='} {thr})")

    if checked == 0:
        warn("Cap mètrica amb llindar definit — executa capture per fixar el baseline")
        return 0

    if regressions:
        for r in regressions:
            fail(f"Regressió: {r}")
        if status == "observe":
            warn("Estat observe: NO bloqueja (encara). Executa capture per activar el ratchet.")
            return 0
        fail("Has empitjorat respecte del baseline. Corregeix abans de tancar.")
        return 1

    ok(f"Ratchet OK ({checked} mètriques no empitjoren el baseline)")
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--root", type=Path, default=Path.cwd())
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_init = sub.add_parser("init", help="Crea baseline.json buit (estat observe)")
    p_init.add_argument("--force", action="store_true")

    p_cap = sub.add_parser("capture", help="Fixa llindars des de metrics.json (estat ratchet)")
    p_cap.add_argument("--tighten", action="store_true", help="Només estreny; mai afluixa (Fase 4)")

    sub.add_parser("check", help="Comprova no-regressió vs baseline")

    args = parser.parse_args(argv)
    root = args.root.resolve()

    if args.cmd == "init":
        return cmd_init(root, args.force)
    if args.cmd == "capture":
        return cmd_capture(root, args.tighten)
    if args.cmd == "check":
        return cmd_check(root)
    return 2


if __name__ == "__main__":
    raise SystemExit(main())

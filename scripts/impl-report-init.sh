#!/usr/bin/env bash
# Genera progress/impl_<slug>.md i progress/manual_<slug>.md des de les plantilles.
# Ús: ./scripts/impl-report-init.sh 002-auth_mock
#     ./scripts/impl-report-init.sh auth_mock   (busca per name)

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

SLUG="${1:?Usage: $0 <id>-<name> | <name>}"
TEMPLATE_IMPL="$ROOT/progress/TEMPLATE_IMPL.md"
TEMPLATE_MANUAL="$ROOT/progress/TEMPLATE_MANUAL.md"
FEATURES="$ROOT/feature_list.json"

for f in "$TEMPLATE_IMPL" "$TEMPLATE_MANUAL"; do
  if [[ ! -f "$f" ]]; then
    echo "Missing $f" >&2
    exit 1
  fi
done

python3 - "$SLUG" "$FEATURES" "$TEMPLATE_IMPL" "$TEMPLATE_MANUAL" "$ROOT" <<'PY'
import json, re, sys
from datetime import date
from pathlib import Path

slug, features_path, template_impl, template_manual, root = sys.argv[1:6]
data = json.loads(Path(features_path).read_text(encoding="utf-8"))

def fmt_id(n: int) -> str:
    return f"{n:03d}"

match = None
if re.fullmatch(r"\d{1,3}-[\w_]+", slug):
    want_id = int(slug.split("-", 1)[0])
    want_name = slug.split("-", 1)[1]
    for f in data["features"]:
        if f["id"] == want_id and f["name"] == want_name:
            match = f
            break
else:
    for f in data["features"]:
        if f["name"] == slug:
            match = f
            break

if not match:
    print(f"No feature for slug: {slug}", file=sys.stderr)
    sys.exit(1)

fid = fmt_id(match["id"])
name = match["name"]
package = match["package"]
spec = match.get("spec") or f"specs/{fid}-{name}/spec.md"
file_slug = f"{fid}-{name}"

replacements = {
    "FEATURE_ID": str(match["id"]),
    "FEATURE_NAME": name,
    "FEATURE_DATE": date.today().isoformat(),
    "FEATURE_PACKAGE": package,
    "FEATURE_SPEC": spec,
    "FEATURE_SLUG": file_slug,
}

def render(template_path: Path) -> str:
    body = template_path.read_text(encoding="utf-8")
    for key, value in replacements.items():
        body = body.replace(key, value)
    return body

def git_diff_block() -> str:
    pkg_dir = Path(root) / package
    if not pkg_dir.is_dir():
        return ""
    import subprocess

    def git_lines(*args):
        try:
            r = subprocess.run(
                ["git", "-C", root, *args],
                capture_output=True,
                text=True,
                check=False,
            )
            return r.stdout.strip()
        except OSError:
            return ""

    diff = "\n".join(
        filter(
            None,
            [
                git_lines("diff", "--name-status", "HEAD", "--", f"{package}/"),
                git_lines("diff", "--name-status", "--", f"{package}/"),
                git_lines("ls-files", "--others", "--exclude-standard", f"{package}/"),
            ],
        )
    )
    if not diff:
        return ""
    return "\n\n## Canvis detectats (git)\n\n```\n" + diff + "\n```\n"

created = []
for kind, template_path in (
    ("impl", Path(template_impl)),
    ("manual", Path(template_manual)),
):
    out = Path(root) / "progress" / f"{kind}_{file_slug}.md"
    if out.exists():
        print(f"Already exists: {out} (not overwritten)", file=sys.stderr)
        continue
    body = render(template_path)
    if kind == "impl":
        body += git_diff_block()
    out.write_text(body, encoding="utf-8")
    created.append(out)

if not created:
    sys.exit(0)

for out in created:
    print(f"Created {out}")
print("Edit cobertura RF-n, verificació automàtica i escenaris M-n abans del reviewer.")
PY

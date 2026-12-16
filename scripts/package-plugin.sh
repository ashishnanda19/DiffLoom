#!/bin/bash
# Builds one zip per skill for a skills marketplace: dist/diffloom-<skill>.zip, each holding
# one folder named after the skill with SKILL.md, LICENSE and scripts/scan.py.
# An argument writes them somewhere else (the tests do).
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"

python3 - "$root" "${1:-$root/dist}" <<'PY'
import pathlib
import sys
import zipfile

root, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
# Keeps the folder out of git without touching the root .gitignore.
(out / ".gitignore").write_text("*\n")

# Outside a Claude Code plugin there is no plugin root: the scanner sits beside SKILL.md.
WHERE = """
## Where the scanner is

In the commands above, replace `SKILL_DIR` with the full path of the folder that holds this
SKILL.md. It needs Python 3.9 or later and git.
"""

for skill in ("review", "send-back", "rules"):
    # A marketplace wants the folder name and the skill name to be the same.
    name = "diffloom-" + skill
    text = (root / "plugin/skills" / skill / "SKILL.md").read_text(encoding="utf-8")
    text = text.replace("\nname: %s\n" % skill, "\nname: %s\n" % name, 1)
    text = text.replace("${CLAUDE_PLUGIN_ROOT}", "SKILL_DIR") + WHERE
    entries = [
        ("SKILL.md", text.encode("utf-8")),
        ("LICENSE", (root / "plugin/LICENSE").read_bytes()),
        ("scripts/scan.py", (root / "plugin/scripts/scan.py").read_bytes()),
    ]
    target = out / (name + ".zip")
    # Mode "w" starts the archive again, so nothing from an earlier build stays in it.
    with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as archive:
        for path, data in entries:
            info = zipfile.ZipInfo("%s/%s" % (name, path), (2026, 1, 1, 0, 0, 0))
            info.external_attr = (0o755 if path.endswith(".py") else 0o644) << 16
            info.compress_type = zipfile.ZIP_DEFLATED
            archive.writestr(info, data)
    print("Built %s" % target)
PY

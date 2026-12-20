#!/usr/bin/env bash
# Print the CHANGELOG.md section for a version such as 1.7.6.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
VERSION="${1:?version required}"
CHANGELOG="${ROOT}/CHANGELOG.md"

if [[ ! -f "${CHANGELOG}" ]]; then
  echo "CHANGELOG.md is missing." >&2
  exit 1
fi

python3 - "${CHANGELOG}" "${VERSION}" <<'PY'
import pathlib
import re
import sys

changelog_path = pathlib.Path(sys.argv[1])
version = sys.argv[2]
text = changelog_path.read_text(encoding="utf-8")
pattern = re.compile(rf"^## v?{re.escape(version)}\s*$", re.MULTILINE)
match = pattern.search(text)
if not match:
    sys.stderr.write(f"No CHANGELOG.md section found for version {version}.\n")
    sys.exit(1)

start = match.end()
next_heading = re.search(r"^## ", text[start:], re.MULTILINE)
section = text[start:start + next_heading.start()] if next_heading else text[start:]
section = section.strip()
if not section:
    sys.stderr.write(f"CHANGELOG.md section for version {version} is empty.\n")
    sys.exit(1)

print(section)
PY

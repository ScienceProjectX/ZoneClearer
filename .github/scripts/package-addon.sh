#!/usr/bin/env bash
# Build the two GitHub release zips for ZoneClearer.
# Each zip contains ZoneClearer/ with addon files, fetched SPF nav/road data,
# and license/credit files required by GPL-3.0.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ADDON_DIR="${ROOT}/ZoneClearer"
OUT_DIR="${1:-${ROOT}/dist}"
VERSION="${2:-}"

mkdir -p "${OUT_DIR}"
OUT_DIR="$(cd "${OUT_DIR}" && pwd)"

CORE_FILES=(
  ZoneClearer.toc
  SecretsData.lua
  RecipesData.lua
  PetsData.lua
  TrainersData.lua
  QuestData.lua
  SpawnRespawn.lua
  SpawnInfo.lua
  Floors.lua
  Mesas.lua
  Pathfinder.lua
  Router.lua
  GuardFlag.lua
  Arrow.lua
  Exits.lua
  Trail.lua
  ZoneRep.lua
  HunterSupplies.lua
  UI.lua
  Polish.lua
  API.lua
  Debug.lua
  BugReport.lua
  Bindings.xml
  Core.lua
  ZoneClearerIcon.tga
)

if [[ -z "${VERSION}" ]]; then
  VERSION="$(sed -n 's/^## Version:[[:space:]]*//p' "${ADDON_DIR}/ZoneClearer.toc" | head -n1 | tr -d '\r')"
fi

if [[ ! "${VERSION}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Invalid addon version: '${VERSION}'" >&2
  exit 1
fi

TOC_VERSION="$(sed -n 's/^## Version:[[:space:]]*//p' "${ADDON_DIR}/ZoneClearer.toc" | head -n1 | tr -d '\r')"
if [[ "${TOC_VERSION}" != "${VERSION}" ]]; then
  echo "TOC Version '${TOC_VERSION}' does not match requested version '${VERSION}'." >&2
  exit 1
fi

missing=0
for file in "${CORE_FILES[@]}"; do
  if [[ ! -f "${ADDON_DIR}/${file}" ]]; then
    echo "Missing required addon file: ZoneClearer/${file}" >&2
    missing=1
  fi
done
if [[ "${missing}" -ne 0 ]]; then
  exit 1
fi

# Local checkouts omit the 35 MB nav payload. Packaging requires a fetch first.
if [[ ! -d "${ADDON_DIR}/Nav" || ! -f "${ADDON_DIR}/Data/RoadCells.lua" || ! -f "${ADDON_DIR}/Data/RoadEdges.lua" || ! -f "${ADDON_DIR}/Data/Heights.lua" || ! -f "${ADDON_DIR}/Data/Portals.lua" ]]; then
  echo "Nav/road data is missing. Run bash .github/scripts/fetch-spf-nav.sh first." >&2
  exit 1
fi

mapfile -t NAV_LUA < <(find "${ADDON_DIR}/Nav" -maxdepth 1 -type f -name '*.lua' | sort)
if [[ "${#NAV_LUA[@]}" -lt 3 ]]; then
  echo "Expected fetched Nav/*.lua files; found ${#NAV_LUA[@]}." >&2
  exit 1
fi
for required in Nav0.lua Nav1.lua Nav2991.lua NavManifest.lua; do
  if [[ ! -f "${ADDON_DIR}/Nav/${required}" ]]; then
    echo "Missing required nav file: ZoneClearer/Nav/${required}" >&2
    exit 1
  fi
done
if [[ ! -f "${ADDON_DIR}/Nav/SPF_LICENSE" ]]; then
  echo "Missing ZoneClearer/Nav/SPF_LICENSE" >&2
  exit 1
fi

if ! command -v luac5.1 >/dev/null 2>&1; then
  echo "luac5.1 is required to validate packaged Lua files." >&2
  exit 1
fi
for file in "${NAV_LUA[@]}"; do
  luac5.1 -p "${file}"
done
luac5.1 -p "${ADDON_DIR}/Data/RoadCells.lua"
luac5.1 -p "${ADDON_DIR}/Data/RoadEdges.lua"
luac5.1 -p "${ADDON_DIR}/Data/Heights.lua"
luac5.1 -p "${ADDON_DIR}/Data/Portals.lua"

STAGE="$(mktemp -d)"
trap 'rm -rf "${STAGE}"' EXIT
mkdir -p "${STAGE}/ZoneClearer/Nav" "${STAGE}/ZoneClearer/Data"

for file in "${CORE_FILES[@]}"; do
  cp -p "${ADDON_DIR}/${file}" "${STAGE}/ZoneClearer/${file}"
done
cp -p "${NAV_LUA[@]}" "${STAGE}/ZoneClearer/Nav/"
cp -p "${ADDON_DIR}/Nav/SPF_LICENSE" "${STAGE}/ZoneClearer/Nav/SPF_LICENSE"
cp -p "${ADDON_DIR}/Data/RoadCells.lua" "${STAGE}/ZoneClearer/Data/RoadCells.lua"
cp -p "${ADDON_DIR}/Data/RoadEdges.lua" "${STAGE}/ZoneClearer/Data/RoadEdges.lua"
cp -p "${ADDON_DIR}/Data/Heights.lua" "${STAGE}/ZoneClearer/Data/Heights.lua"
cp -p "${ADDON_DIR}/Data/Portals.lua" "${STAGE}/ZoneClearer/Data/Portals.lua"
cp -p "${ROOT}/LICENSE" "${STAGE}/ZoneClearer/LICENSE"
cp -p "${ROOT}/CREDITS.md" "${STAGE}/ZoneClearer/CREDITS.md"
cp -p "${ROOT}/NOTICE" "${STAGE}/ZoneClearer/NOTICE"
cp -p "${ROOT}/THIRD_PARTY_LICENSES.md" "${STAGE}/ZoneClearer/THIRD_PARTY_LICENSES.md"

# Rewrite the packaged TOC so nav/road files load, while the git TOC stays
# loadable in a checkout that has not fetched those files.
{
  grep -E '^##' "${ADDON_DIR}/ZoneClearer.toc"
  echo
  echo "SecretsData.lua"
  echo "RecipesData.lua"
  echo "PetsData.lua"
  echo "TrainersData.lua"
  echo "QuestData.lua"
  echo "SpawnRespawn.lua"
  echo "SpawnInfo.lua"
  echo "Floors.lua"
  echo "Mesas.lua"
  for file in "${NAV_LUA[@]}"; do
    echo "Nav/$(basename "${file}")"
  done
  echo "Data/RoadCells.lua"
  echo "Data/RoadEdges.lua"
  echo "Data/Heights.lua"
  echo "Data/Portals.lua"
  echo "Pathfinder.lua"
  echo "Router.lua"
  echo "GuardFlag.lua"
  echo "Arrow.lua"
  echo "Exits.lua"
  echo "Trail.lua"
  echo "ZoneRep.lua"
  echo "HunterSupplies.lua"
  echo "UI.lua"
  echo "Polish.lua"
  echo "API.lua"
  echo "Debug.lua"
  echo "BugReport.lua"
  echo "Core.lua"
} > "${STAGE}/ZoneClearer/ZoneClearer.toc"

FOREVER_ZIP="${OUT_DIR}/ZoneClearer-v${VERSION}-forever.zip"
PLAIN_ZIP="${OUT_DIR}/ZoneClearer-v${VERSION}.zip"
rm -f "${FOREVER_ZIP}" "${PLAIN_ZIP}"

(
  cd "${STAGE}"
  zip -X -r "${FOREVER_ZIP}" ZoneClearer >/dev/null
)
cp -p "${FOREVER_ZIP}" "${PLAIN_ZIP}"

verify_zip() {
  local zip_path="$1"
  local listing
  listing="$(zipinfo -1 "${zip_path}")"

  if printf '%s\n' "${listing}" | grep -Ev '^ZoneClearer/' >/dev/null; then
    echo "Zip ${zip_path} has entries outside ZoneClearer/" >&2
    exit 1
  fi

  if ! printf '%s\n' "${listing}" | grep -qx 'ZoneClearer/ZoneClearer.toc'; then
    echo "Zip ${zip_path} is missing ZoneClearer/ZoneClearer.toc" >&2
    exit 1
  fi
  if ! printf '%s\n' "${listing}" | grep -qx 'ZoneClearer/Pathfinder.lua'; then
    echo "Zip ${zip_path} is missing Pathfinder.lua" >&2
    exit 1
  fi
  if ! printf '%s\n' "${listing}" | grep -q '^ZoneClearer/Nav/Nav0.lua$'; then
    echo "Zip ${zip_path} is missing fetched nav data" >&2
    exit 1
  fi
  if ! printf '%s\n' "${listing}" | grep -qx 'ZoneClearer/Data/RoadCells.lua'; then
    echo "Zip ${zip_path} is missing RoadCells.lua" >&2
    exit 1
  fi
  if ! printf '%s\n' "${listing}" | grep -qx 'ZoneClearer/Data/Heights.lua'; then
    echo "Zip ${zip_path} is missing Heights.lua" >&2
    exit 1
  fi
  if ! printf '%s\n' "${listing}" | grep -qx 'ZoneClearer/Data/Portals.lua'; then
    echo "Zip ${zip_path} is missing Portals.lua" >&2
    exit 1
  fi
  if ! printf '%s\n' "${listing}" | grep -qx 'ZoneClearer/Floors.lua'; then
    echo "Zip ${zip_path} is missing Floors.lua" >&2
    exit 1
  fi
  if ! printf '%s\n' "${listing}" | grep -qx 'ZoneClearer/SpawnRespawn.lua'; then
    echo "Zip ${zip_path} is missing SpawnRespawn.lua" >&2
    exit 1
  fi
  if ! printf '%s\n' "${listing}" | grep -qx 'ZoneClearer/SpawnInfo.lua'; then
    echo "Zip ${zip_path} is missing SpawnInfo.lua" >&2
    exit 1
  fi
  if ! printf '%s\n' "${listing}" | grep -qx 'ZoneClearer/LICENSE'; then
    echo "Zip ${zip_path} is missing LICENSE" >&2
    exit 1
  fi
  if ! printf '%s\n' "${listing}" | grep -qx 'ZoneClearer/CREDITS.md'; then
    echo "Zip ${zip_path} is missing CREDITS.md" >&2
    exit 1
  fi
  if printf '%s\n' "${listing}" | grep -E '(CHANGELOG\.md|README\.md|\.github/)' >/dev/null; then
    echo "Zip ${zip_path} includes repository files that must not ship." >&2
    exit 1
  fi
}

verify_zip "${FOREVER_ZIP}"
verify_zip "${PLAIN_ZIP}"

echo "FOREVER_ZIP=${FOREVER_ZIP}"
echo "PLAIN_ZIP=${PLAIN_ZIP}"
echo "VERSION=${VERSION}"

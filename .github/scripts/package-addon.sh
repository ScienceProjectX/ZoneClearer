#!/usr/bin/env bash
# Build the two GitHub release zips for ZoneClearer.
# Each zip contains only ZoneClearer/ plus the eight addon files.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ADDON_DIR="${ROOT}/ZoneClearer"
OUT_DIR="${1:-${ROOT}/dist}"
VERSION="${2:-}"

# Resolve before zipping: the zip step runs from a temporary directory.
mkdir -p "${OUT_DIR}"
OUT_DIR="$(cd "${OUT_DIR}" && pwd)"

ADDON_FILES=(
  ZoneClearer.toc
  SecretsData.lua
  QuestData.lua
  Router.lua
  Arrow.lua
  UI.lua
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
for file in "${ADDON_FILES[@]}"; do
  if [[ ! -f "${ADDON_DIR}/${file}" ]]; then
    echo "Missing required addon file: ZoneClearer/${file}" >&2
    missing=1
  fi
done
if [[ "${missing}" -ne 0 ]]; then
  exit 1
fi

mapfile -t found_entries < <(find "${ADDON_DIR}" -mindepth 1 -maxdepth 1 -printf '%f\n' | sort)
expected_files="$(printf '%s\n' "${ADDON_FILES[@]}" | sort)"
found_files="$(printf '%s\n' "${found_entries[@]}")"
if [[ "${found_files}" != "${expected_files}" ]]; then
  echo "ZoneClearer/ must contain exactly the eight addon files." >&2
  echo "Found:" >&2
  printf '%s\n' "${found_entries[@]}" >&2
  exit 1
fi

STAGE="$(mktemp -d)"
trap 'rm -rf "${STAGE}"' EXIT
mkdir -p "${STAGE}/ZoneClearer"
for file in "${ADDON_FILES[@]}"; do
  cp -p "${ADDON_DIR}/${file}" "${STAGE}/ZoneClearer/${file}"
done

FOREVER_ZIP="${OUT_DIR}/ZoneClearer-v${VERSION}-forever.zip"
PLAIN_ZIP="${OUT_DIR}/ZoneClearer-v${VERSION}.zip"
rm -f "${FOREVER_ZIP}" "${PLAIN_ZIP}"

(
  cd "${STAGE}"
  zip -X "${FOREVER_ZIP}" \
    ZoneClearer/ZoneClearer.toc \
    ZoneClearer/SecretsData.lua \
    ZoneClearer/QuestData.lua \
    ZoneClearer/Router.lua \
    ZoneClearer/Arrow.lua \
    ZoneClearer/UI.lua \
    ZoneClearer/Core.lua \
    ZoneClearer/ZoneClearerIcon.tga >/dev/null
)
cp -p "${FOREVER_ZIP}" "${PLAIN_ZIP}"

verify_zip() {
  local zip_path="$1"
  local listing
  listing="$(zipinfo -1 "${zip_path}")"
  local expected
  expected="$(printf 'ZoneClearer/%s\n' "${ADDON_FILES[@]}" | sort)"
  local actual
  actual="$(printf '%s\n' "${listing}" | sed '/\/$/d' | sort)"

  if [[ "${actual}" != "${expected}" ]]; then
    echo "Zip layout mismatch in ${zip_path}" >&2
    echo "Expected:" >&2
    printf '%s\n' "${expected}" >&2
    echo "Actual:" >&2
    printf '%s\n' "${listing}" >&2
    exit 1
  fi

  if printf '%s\n' "${listing}" | grep -Ev '^ZoneClearer/' >/dev/null; then
    echo "Zip ${zip_path} has entries outside ZoneClearer/" >&2
    exit 1
  fi

  if printf '%s\n' "${listing}" | grep -E '(CHANGELOG\.md|LICENSE|README\.md|\.github/)' >/dev/null; then
    echo "Zip ${zip_path} includes repository files that must not ship." >&2
    exit 1
  fi
}

verify_zip "${FOREVER_ZIP}"
verify_zip "${PLAIN_ZIP}"

echo "FOREVER_ZIP=${FOREVER_ZIP}"
echo "PLAIN_ZIP=${PLAIN_ZIP}"
echo "VERSION=${VERSION}"

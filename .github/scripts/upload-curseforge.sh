#!/usr/bin/env bash
# Upload a packaged ZoneClearer zip to CurseForge.
# Requires CF_API_KEY. Does not print the token.
set -euo pipefail

ZIP_PATH="${1:?zip path required}"
VERSION="${2:?version required}"
CHANGELOG_FILE="${3:?changelog file required}"

CF_API_URL="${CF_API_URL:-https://wow.curseforge.com/api}"
CF_PROJECT_ID="${CF_PROJECT_ID:-1888239}"
FOREVER_TYPE_ID="${FOREVER_TYPE_ID:-88568}"
QUESTIEDB_SLUG="${QUESTIEDB_SLUG:-questiedb}"
QUESTIEDB_PROJECT_ID="${QUESTIEDB_PROJECT_ID:-1696795}"

if [[ -z "${CF_API_KEY:-}" ]]; then
  echo "CF_API_KEY is not set." >&2
  exit 1
fi

if [[ ! -f "${ZIP_PATH}" ]]; then
  echo "Zip not found: ${ZIP_PATH}" >&2
  exit 1
fi

if [[ ! -f "${CHANGELOG_FILE}" ]]; then
  echo "Changelog file not found: ${CHANGELOG_FILE}" >&2
  exit 1
fi

cf_get() {
  local path="$1"
  curl -sS \
    -H "Accept: application/json" \
    -H "X-Api-Token: ${CF_API_KEY}" \
    "${CF_API_URL}${path}"
}

GAME_VERSION_IDS=()
if [[ -n "${CF_GAME_VERSION_IDS:-}" ]]; then
  IFS=',' read -r -a GAME_VERSION_IDS <<< "${CF_GAME_VERSION_IDS}"
  echo "Using CurseForge game version ids ${CF_GAME_VERSION_IDS}."
else
  echo "Resolving WoW Forever game versions from ${CF_API_URL}/game/versions"
  VERSIONS_JSON="$(cf_get "/game/versions")"
  if ! printf '%s' "${VERSIONS_JSON}" | jq -e 'type == "array"' >/dev/null 2>&1; then
    echo "Primary game versions endpoint did not return a JSON array; trying /game/wow/versions."
    VERSIONS_JSON="$(cf_get "/game/wow/versions")"
  fi

  if ! printf '%s' "${VERSIONS_JSON}" | jq -e 'type == "array"' >/dev/null 2>&1; then
    echo "Could not read CurseForge game versions." >&2
    printf '%s\n' "${VERSIONS_JSON}" >&2
    exit 1
  fi

  resolve_version_id() {
    local name="$1"
    printf '%s' "${VERSIONS_JSON}" | jq -r \
      --arg name "${name}" \
      --argjson type_id "${FOREVER_TYPE_ID}" '
        [
          .[]
          | select(.name == $name)
          | . + {type: (.gameVersionTypeID // .gameVersionTypeId // 0)}
        ]
        | (map(select(.type == $type_id)) + .)
        | .[0].id // empty
      '
  }

  ID_1602="$(resolve_version_id "1.60.2")"
  ID_1601="$(resolve_version_id "1.60.1")"

  if [[ -n "${ID_1602}" ]]; then
    GAME_VERSION_IDS+=("${ID_1602}")
    echo "Tagged Forever 1.60.2 as CurseForge version id ${ID_1602}."
  else
    echo "CurseForge has no Forever game version named 1.60.2."
  fi
  if [[ -n "${ID_1601}" ]]; then
    GAME_VERSION_IDS+=("${ID_1601}")
    echo "Tagged Forever 1.60.1 as CurseForge version id ${ID_1601}."
  else
    echo "CurseForge has no Forever game version named 1.60.1."
  fi
fi

if [[ "${#GAME_VERSION_IDS[@]}" -eq 0 ]]; then
  echo "No CurseForge game version ids were available. Refusing to upload an untagged file." >&2
  exit 1
fi

GAME_VERSIONS_JSON="$(printf '%s\n' "${GAME_VERSION_IDS[@]}" | jq -s 'map(tonumber)')"
DISPLAY_NAME="ZoneClearer v${VERSION}"

METADATA="$(jq -nc \
  --rawfile changelog "${CHANGELOG_FILE}" \
  --arg display_name "${DISPLAY_NAME}" \
  --argjson game_versions "${GAME_VERSIONS_JSON}" \
  --arg slug "${QUESTIEDB_SLUG}" \
  --argjson project_id "${QUESTIEDB_PROJECT_ID}" \
  '{
    changelog: $changelog,
    changelogType: "markdown",
    displayName: $display_name,
    gameVersions: $game_versions,
    releaseType: "release",
    relations: {
      projects: [
        {
          slug: $slug,
          projectID: $project_id,
          type: "requiredDependency"
        }
      ]
    }
  }')"

echo "Uploading $(basename "${ZIP_PATH}") to CurseForge project ${CF_PROJECT_ID}."
echo "Release type: release"
echo "Game version ids: ${GAME_VERSIONS_JSON}"
echo "Required dependency: ${QUESTIEDB_SLUG} (${QUESTIEDB_PROJECT_ID})"

RESPONSE_FILE="$(mktemp)"
HTTP_STATUS="$(
  curl -sS \
    -o "${RESPONSE_FILE}" \
    -w "%{http_code}" \
    -X POST \
    -H "X-Api-Token: ${CF_API_KEY}" \
    --form-string "metadata=${METADATA}" \
    -F "file=@${ZIP_PATH}" \
    "${CF_API_URL}/projects/${CF_PROJECT_ID}/upload-file"
)"

echo "CurseForge HTTP status: ${HTTP_STATUS}"
cat "${RESPONSE_FILE}"
echo

if [[ "${HTTP_STATUS}" != "200" ]]; then
  echo "CurseForge upload failed." >&2
  rm -f "${RESPONSE_FILE}"
  exit 1
fi

FILE_ID="$(jq -r '.id // empty' "${RESPONSE_FILE}")"
rm -f "${RESPONSE_FILE}"
if [[ -z "${FILE_ID}" ]]; then
  echo "CurseForge upload succeeded but returned no file id." >&2
  exit 1
fi

echo "CurseForge file id: ${FILE_ID}"

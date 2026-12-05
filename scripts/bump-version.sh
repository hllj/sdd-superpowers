#!/usr/bin/env bash
# Sets the release version everywhere it is written, or checks that the places agree.
#   scripts/bump-version.sh X.Y.Z    set the version
#   scripts/bump-version.sh --check  exit 1 if the places differ
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PLUGIN="${ROOT}/.claude-plugin/plugin.json"
MARKET="${ROOT}/.claude-plugin/marketplace.json"
PIN="${ROOT}/tests/test_structure.sh"
VERSION_RE='[0-9]+\.[0-9]+\.[0-9]+'

TMP=$(mktemp -d)
trap 'rm -rf "${TMP}"' EXIT

usage() { echo "usage: bump-version.sh X.Y.Z | --check" >&2; exit 2; }

# versions_in <file> <line-pattern>: the versions on the matching lines, space separated.
versions_in() { { grep -E "$2" "$1" || true; } | { grep -oE "${VERSION_RE}" || true; } | tr '\n' ' '; }

# set_versions <file> <line-pattern> <version>: rewrites only matching lines; keeps the file's mode.
set_versions() {
  local file="$1" pattern="$2" version="$3"
  sed -E "/${pattern}/s/${VERSION_RE}/${version}/g" "${file}" > "${TMP}/out"
  cat "${TMP}/out" > "${file}"
}

FILES=("${PLUGIN}" "${MARKET}" "${PIN}")
PATTERNS=('"version":' '"version":' 'versions equal and')

# Every place must exist before anything is read as agreeing or written.
for i in "${!FILES[@]}"; do
  if ! grep -qE "${PATTERNS[$i]}" "${FILES[$i]}"; then
    echo "error: no version line in ${FILES[$i]#"${ROOT}"/}" >&2
    exit 1
  fi
done

[[ $# -eq 1 ]] || usage

if [[ "$1" == "--check" ]]; then
  expected=$(versions_in "${PLUGIN}" "${PATTERNS[0]}")
  expected="${expected%% *}"
  status=0
  for i in "${!FILES[@]}"; do
    found=$(versions_in "${FILES[$i]}" "${PATTERNS[$i]}")
    echo "${FILES[$i]#"${ROOT}"/}: ${found}"
    for v in ${found}; do # word splitting intended: space-separated versions
      [[ "${v}" == "${expected}" ]] || status=1
    done
  done
  [[ ${status} -eq 0 ]] || echo "error: versions differ from plugin.json (${expected})" >&2
  exit "${status}"
fi

[[ "$1" =~ ^${VERSION_RE}$ ]] || usage
for i in "${!FILES[@]}"; do
  set_versions "${FILES[$i]}" "${PATTERNS[$i]}" "$1"
done
echo "Version set to $1. Now add a '## [$1]' section to CHANGELOG.md."

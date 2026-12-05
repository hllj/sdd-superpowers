#!/usr/bin/env bash
# tests/cli/test_bump_version.sh — scripts/bump-version.sh, run on a copy of the files it edits.
set -uo pipefail  # intentionally omits -e: assertions run commands that fail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

echo "--- test_bump_version.sh ---"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
FILES=(.claude-plugin/plugin.json .claude-plugin/marketplace.json tests/test_structure.sh)

# fresh: resets $TMP/repo to a copy of the script and the files it edits.
fresh() {
  rm -rf "${TMP}/repo"
  mkdir -p "${TMP}/repo/scripts" "${TMP}/repo/.claude-plugin" "${TMP}/repo/tests"
  cp "${ROOT}/scripts/bump-version.sh" "${TMP}/repo/scripts/" 2>/dev/null
  local f
  for f in "${FILES[@]}"; do cp "${ROOT}/${f}" "${TMP}/repo/${f}"; done
}
bump() { OUT=$(bash "${TMP}/repo/scripts/bump-version.sh" "$@" 2>&1); CODE=$?; }
plugin_v() { jq -r .version "${TMP}/repo/.claude-plugin/plugin.json"; }
market_v() { jq -r '.plugins[0].version' "${TMP}/repo/.claude-plugin/marketplace.json"; }
pin_line() { grep -F 'versions equal and' "${TMP}/repo/tests/test_structure.sh"; }
snapshot() { local f; for f in "${FILES[@]}"; do cat "${TMP}/repo/${f}"; done; }

fresh
OLD=$(plugin_v)
bump --check
assert_eq "${CODE}" "0" "--check passes when all three files agree"
assert_has "${OUT}" "${OLD}" "--check prints the current version"

bump 99.1.2
assert_eq "${CODE}" "0" "bump exits 0"
assert_eq "$(plugin_v)" "99.1.2" "bump updates plugin.json"
assert_eq "$(market_v)" "99.1.2" "bump updates marketplace.json"
assert_eq "$(pin_line)" 'assert_eq "${PV} ${MV}" "99.1.2 99.1.2" "versions equal and 99.1.2"' "bump updates the structure test pin"
assert_eq "$(diff "${ROOT}/tests/test_structure.sh" "${TMP}/repo/tests/test_structure.sh" | grep -c '^>')" "1" \
  "bump changes only the pin line of the structure test"
assert_has "${OUT}" "CHANGELOG" "bump reminds about the CHANGELOG section"

fresh
sed "s/\"version\": \"${OLD}\"/\"version\": \"0.0.1\"/" "${ROOT}/.claude-plugin/marketplace.json" > "${TMP}/repo/.claude-plugin/marketplace.json"
bump --check
assert_eq "${CODE}" "1" "--check fails when marketplace.json differs"
assert_has "${OUT}" "0.0.1" "--check shows the differing version"
bump 99.1.2
assert_eq "${CODE}" "0" "bump repairs drift"
assert_eq "$(market_v)" "99.1.2" "bump repairs drift in marketplace.json"

fresh
BEFORE=$(snapshot)
for bad in "" v1.2.3 1.2 1.2.3.4 "1.2.x"; do
  bump "${bad}"
  assert_eq "${CODE}" "2" "rejects '${bad}' with exit 2"
done
assert_eq "$(snapshot)" "${BEFORE}" "rejected input changes nothing"

fresh
grep -vF 'versions equal and' "${ROOT}/tests/test_structure.sh" > "${TMP}/repo/tests/test_structure.sh"
BEFORE=$(snapshot)
bump 99.1.2
assert_eq "${CODE}" "1" "fails when a version line is missing"
assert_eq "$(snapshot)" "${BEFORE}" "a missing version line changes nothing"

summarize

#!/usr/bin/env bash
# tests/cli/test_sdd_steering.sh — `sdd steering <skill>` (spec 032 T3). Injected into skills: always exit 0.
set -uo pipefail  # intentionally omits -e: assertions run commands that fail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"

echo "--- test_sdd_steering.sh ---"

new_tmp; PROJ="${TMP}"
mkdir -p "${PROJ}/.claude/memory/steering"
cp "${FIX}"/steering/*.md "${PROJ}/.claude/memory/steering/"
SDD_CWD="${PROJ}"

# --- only matching files, each under an === header
run_sdd steering sdd-plan
assert_eq "${CODE}" "0" "prints only matching files with === headers: exit 0"
HEADERS=$(printf '%s\n' "${OUT}" | grep '^=== ' | sed 's#^=== .*/\([^/]*\.md\) ===$#\1#' | tr '\n' ' ')
assert_eq "${HEADERS}" "conventions.md tech-stack.md " "prints only matching files with === headers"
assert_has "${OUT}" "CONVENTIONS-BODY" "prints only matching files with === headers: content of a match"
assert_has "${OUT}" "TECH-STACK-BODY" "prints only matching files with === headers: content of the other match"
assert_lacks "${OUT}" "TEST-STRATEGY-BODY" "prints only matching files: loaded-by without the skill is skipped"
assert_lacks "${OUT}" "TEAM-PRACTICES-BODY" "prints only matching files: sdd-planning does not match sdd-plan"
FIRST=$(printf '%s\n' "${OUT}" | sed -n '1p')
assert_eq "$([[ "${FIRST}" =~ ^===\ .*\.claude/memory/steering/conventions\.md\ ===$ ]] && echo header || echo "${FIRST}")" "header" \
  "header is '=== <path> ===' and ends in the steering file path"

run_sdd steering sdd-execute
assert_eq "$(printf '%s\n' "${OUT}" | grep -c '^=== ')" "2" "a skill listed in two files gets both"
run_sdd steering session-wrap
assert_has "${OUT}" "TEAM-PRACTICES-BODY" "a skill in a multi-value loaded-by list matches"

# --- no match, no steering dir
run_sdd steering finishing-a-development-branch
assert_eq "${CODE}" "0" "no match exits 0 empty: exit 0"
assert_eq "${OUT}" "" "no match exits 0 empty"
new_tmp
SDD_CWD="${TMP}" run_sdd steering sdd-plan
assert_eq "${CODE}" "0" "steering with no steering dir exits 0 empty: exit 0"
assert_eq "${OUT}" "" "steering with no steering dir exits 0 empty"
mkdir -p "${TMP}/.claude/memory/steering"
SDD_CWD="${TMP}" run_sdd steering sdd-plan
assert_eq "${CODE}" "0" "empty steering dir exits 0"
assert_eq "${OUT}" "" "empty steering dir prints nothing"

# --- skill name is data
SDD_CWD="${PROJ}" run_sdd steering '.*'
assert_eq "${OUT}" "" "skill name is matched literally, not as a pattern"

# --- a steering file with no frontmatter is skipped, even when it mentions the skill
printf '# No frontmatter\n\nloaded-by: sdd-plan\nNOFM-BODY\n' > "${PROJ}/.claude/memory/steering/nofm.md"
run_sdd steering sdd-plan
assert_eq "${CODE}" "0" "file without frontmatter: exit 0"
assert_lacks "${OUT}" "NOFM-BODY" "file without frontmatter is skipped"
assert_has "${OUT}" "CONVENTIONS-BODY" "file without frontmatter: matching files still print"

# --- usage errors exit 2
SDD_CWD="${PROJ}"
run_sdd steering;            assert_eq "${CODE}" "2" "usage error exits 2: no skill"
run_sdd steering sdd-plan x; assert_eq "${CODE}" "2" "usage error exits 2: extra argument"

summarize

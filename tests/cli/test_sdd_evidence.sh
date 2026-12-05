#!/usr/bin/env bash
# tests/cli/test_sdd_evidence.sh — `sdd evidence-check <spec-dir> [--ref <commit>]` (spec 032 T4)
set -uo pipefail  # intentionally omits -e: assertions run commands that fail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"

echo "--- test_sdd_evidence.sh ---"

SPEC_REL="docs/specs/032-feat"
new_repo
SDD_CWD="${REPO}"
mkdir -p "${REPO}/${SPEC_REL}"
EV="${REPO}/${SPEC_REL}/evidence.md"
# The failure reason goes to stderr; stdout stays empty (the merge-gate hook and callers read the exit code only).
reason() { printf '%s' "${ERR}"; }
assert_quiet_stdout() { assert_eq "${OUT}" "" "$1: stdout empty"; }

# --- working copy
printf '# Evidence\n\n**Status:** PASS\n' > "${EV}"
run_sdd evidence-check "${SPEC_REL}"
assert_eq "${CODE}" "0" "PASS exits 0"
assert_quiet_stdout "PASS exits 0"
assert_eq "${ERR}" "" "PASS exits 0: stderr empty"
run_sdd evidence-check "${REPO}/${SPEC_REL}"
assert_eq "${CODE}" "0" "PASS exits 0 for an absolute spec dir"

rm -f "${EV}"
run_sdd evidence-check "${SPEC_REL}"
assert_eq "${CODE}" "1" "missing → no evidence.md: exit 1"
assert_quiet_stdout "missing → no evidence.md: exit 1"
assert_has "$(reason)" "no evidence.md" "missing → no evidence.md"

printf '# Evidence\n\n**Status:** FAIL\n' > "${EV}"
run_sdd evidence-check "${SPEC_REL}"
assert_eq "${CODE}" "1" "FAIL → Status FAIL: exit 1"
assert_quiet_stdout "FAIL → Status FAIL: exit 1"
assert_has "$(reason)" "Status FAIL" "FAIL → Status FAIL"

printf '# Evidence\n\nNo status here.\n' > "${EV}"
run_sdd evidence-check "${SPEC_REL}"
assert_eq "${CODE}" "1" "no status line → no Status line: exit 1"
assert_quiet_stdout "no status line → no Status line: exit 1"
assert_has "$(reason)" "no Status line" "no status line → no Status line"

for body in 'status: pass' '**Status:** PASS (pending)' 'see **Status:** PASS later' '**Status:**  PASS'; do
  printf '# Evidence\n\n%s\n' "${body}" > "${EV}"
  run_sdd evidence-check "${SPEC_REL}"
  assert_eq "${CODE}" "1" "only the exact line **Status:** PASS passes: '${body}'"
done

# --- --ref reads the committed tree, not the working copy
printf '# Evidence\n\n**Status:** PASS\n' > "${EV}"
g add -A; g commit -q -m "evidence PASS"
printf '# Evidence\n\n**Status:** FAIL\n' > "${EV}"
run_sdd evidence-check "${SPEC_REL}" --ref HEAD
assert_eq "${CODE}" "0" "--ref reads committed tree, not working copy: committed PASS wins over a FAIL working copy"
run_sdd evidence-check "${SPEC_REL}"
assert_eq "${CODE}" "1" "--ref reads committed tree, not working copy: without --ref the working copy is read"
g checkout -q -- "${SPEC_REL}/evidence.md"
printf '# Evidence\n\n**Status:** FAIL\n' > "${EV}"; g add -A; g commit -q -m "evidence FAIL"
printf '# Evidence\n\n**Status:** PASS\n' > "${EV}"
run_sdd evidence-check "${SPEC_REL}" --ref HEAD
assert_eq "${CODE}" "1" "--ref reads committed tree, not working copy: committed FAIL wins over a PASS working copy"
assert_has "$(reason)" "Status FAIL" "--ref: reason names Status FAIL"
run_sdd evidence-check "${SPEC_REL}" --ref HEAD~1
assert_eq "${CODE}" "0" "--ref accepts an older commit"
g rm -q -f "${SPEC_REL}/evidence.md"; g commit -q -m "drop evidence"
run_sdd evidence-check "${SPEC_REL}" --ref HEAD
assert_eq "${CODE}" "1" "--ref with no evidence.md in the tree: exit 1"
assert_quiet_stdout "--ref with no evidence.md in the tree: exit 1"
assert_has "$(reason)" "no evidence.md" "--ref with no evidence.md in the tree: no evidence.md"

# --- usage errors exit 2
run_sdd evidence-check;                         assert_eq "${CODE}" "2" "usage error exits 2: no arguments"
run_sdd evidence-check "${SPEC_REL}" --ref;     assert_eq "${CODE}" "2" "usage error exits 2: --ref without a commit"
run_sdd evidence-check "${SPEC_REL}" --bad x;   assert_eq "${CODE}" "2" "usage error exits 2: unknown option"
run_sdd evidence-check "${SPEC_REL}" extra;     assert_eq "${CODE}" "2" "usage error exits 2: stray argument"

summarize

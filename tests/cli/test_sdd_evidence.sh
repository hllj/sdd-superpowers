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
echo base > "${REPO}/code"; g add -A; g commit -q -m "code"
SHA=$(g rev-parse HEAD)
printf '# Evidence\n\n**Status:** PASS\n**SHA:** %s\n' "${SHA}" > "${EV}"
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

# --- --ref binds PASS to the reviewed SHA
at_ref() { run_sdd evidence-check "${SPEC_REL}" --ref HEAD; }
commit_ev() { mkdir -p "${REPO}/${SPEC_REL}"; printf '**Status:** PASS\n%s\n' "$1" > "${EV}"; g add -A; g commit -q -m ev; }
commit_ev ""
at_ref; assert_eq "${CODE}" "1" "--ref without a SHA line fails"; assert_has "$(reason)" "no SHA line" "--ref: names the missing SHA"
commit_ev "**SHA:** deadbeef"
at_ref; assert_eq "${CODE}" "1" "--ref with an unknown SHA fails"; assert_has "$(reason)" "not an ancestor" "--ref: names the bad SHA"
SHA=$(g rev-parse HEAD)
commit_ev "**SHA:** ${SHA}"
mkdir -p "${REPO}/docs/lessons" "${REPO}/.claude/memory"
echo p > "${REPO}/${SPEC_REL}/progress.md"; echo l > "${REPO}/docs/lessons/l.md"; echo m > "${REPO}/.claude/memory/m.md"
g add -A; g commit -q -m bookkeeping
at_ref; assert_eq "${CODE}" "0" "bookkeeping commits after the SHA still pass"
echo changed > "${REPO}/code"; g add -A; g commit -q -m "code after PASS"
at_ref; assert_eq "${CODE}" "1" "code committed after the SHA fails"; assert_has "$(reason)" "changed since" "--ref: names the change"

# --- usage errors exit 2
run_sdd evidence-check;                         assert_eq "${CODE}" "2" "usage error exits 2: no arguments"
run_sdd evidence-check "${SPEC_REL}" --ref;     assert_eq "${CODE}" "2" "usage error exits 2: --ref without a commit"
run_sdd evidence-check "${SPEC_REL}" --bad x;   assert_eq "${CODE}" "2" "usage error exits 2: unknown option"
run_sdd evidence-check "${SPEC_REL}" extra;     assert_eq "${CODE}" "2" "usage error exits 2: stray argument"

summarize

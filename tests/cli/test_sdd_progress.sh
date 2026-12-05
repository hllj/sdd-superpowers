#!/usr/bin/env bash
# tests/cli/test_sdd_progress.sh — `sdd progress add`, `sdd lint progress`, progress_check_line (spec 032 T1)
set -uo pipefail  # intentionally omits -e: assertions run commands that fail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"
source "${ROOT}/scripts/lib/progress-grammar.sh"

echo "--- test_sdd_progress.sh ---"

# One valid line per prefix (spec 031 Design and Contracts). Moved from the old test_progress_contracts.sh.
GOOD_LINES=(
  'Phase: plan — started — 2026-12-04'
  'Phase: review — complete — 2026-12-04 — evidence PASS'
  'Task T9b: complete — commits abc1234..def5678 — tests: 12 passed'
  'Wave 2: check — file sets disjoint'
  'Ruling: choose A — simpler — cost if wrong: rework'
  'Ruling: spec MINOR v1.1.0: add AC-8 — user asked — cost if wrong: replan'
  'BLOCKED: T3 — missing dependency — escalated to opus'
  'Fix: AC-1.7 — guard empty input — test green'
  'Finding: naming nit in helper — deferred'
  'Handoff: execute — done: wave 1 — next: wave 2 — open: none'
  'Handoff: none — done: nothing — next: brainstorm — open: none'
)
# Each of these must be rejected; the validator cannot pass vacuously.
BAD_LINES=(
  'Final: fixed AC-1.1 — wrong prefix — ok'
  'Phase: bogus — started — 2026-12-04'
  'Phase: plan — started — 12/04/2026'
  'Phase: plan — started'
  'Phase: plan — started — 2026-12-04 — evidence MAYBE'
  'Task T1: complete — commits abc1234 — tests: ok'
  'Wave x: check — detail'
  'Ruling: only one field'
  'Ruling: use A — because X — Y — cost if wrong: z'
  'Ruling: spec HUGE v1.0.0: change — why — cost'
  'BLOCKED: T1 — cause'
  'Fix: AC-1 — what'
  'Finding: summary — maybe'
  'Handoff: execute — done: a — next: b'
  'Handoff: execute — a — b — c'
  ''
  'just some text'
)
EMBEDDED_NEWLINE=$'Phase: plan — started — 2026-12-04\nPhase: plan — complete — 2026-12-04'
FINAL_LINE=$(sed -n '3p' "${HOOK_FIX}/progress_bad_line.md")   # the Final: line from progress_bad_line.md

new_tmp; SPEC_DIR="${TMP}/docs/specs/099-sample"; mkdir -p "${SPEC_DIR}"
printf '%s\n' "${IDENTITY_099}" > "${SPEC_DIR}/progress.md"

# --- valid lines append
BAD_COUNT=0
for l in "${GOOD_LINES[@]}"; do
  run_sdd progress add "${SPEC_DIR}" "${l}"
  last=$(tail -n 1 "${SPEC_DIR}/progress.md")
  [[ "${CODE}" -eq 0 && "${last}" == "${l}" ]] || { BAD_COUNT=$((BAD_COUNT + 1)); echo "    not appended (exit ${CODE}): ${l}"; }
done
assert_eq "${BAD_COUNT}" "0" "valid line of each prefix appends"
assert_eq "$(wc -l < "${SPEC_DIR}/progress.md" | tr -d ' ')" "$(( ${#GOOD_LINES[@]} + 1 ))" "valid lines: identity line plus one line each, nothing else"

# --- invalid lines leave the file byte-identical (RF1)
cp "${SPEC_DIR}/progress.md" "${TMP}/before.md"
REJECT_BAD=0
for l in "${BAD_LINES[@]}" "${EMBEDDED_NEWLINE}" "${FINAL_LINE}"; do
  run_sdd progress add "${SPEC_DIR}" "${l}"
  if [[ "${CODE}" -ne 1 || -z "${ERR}" ]] || ! cmp -s "${SPEC_DIR}/progress.md" "${TMP}/before.md"; then
    REJECT_BAD=$((REJECT_BAD + 1)); echo "    not rejected cleanly (exit ${CODE}, stderr '${ERR}'): ${l}"
  fi
done
assert_eq "${REJECT_BAD}" "0" "invalid line leaves file byte-identical"
assert_has "${FINAL_LINE}" "Final:" "the Final: line is read from progress_bad_line.md"

# --- duplicate started: skipped, exit 0, notice on stderr
printf '%s\nPhase: plan — started — 2026-12-03\n' "${IDENTITY_099}" > "${SPEC_DIR}/progress.md"
cp "${SPEC_DIR}/progress.md" "${TMP}/before.md"
run_sdd progress add "${SPEC_DIR}" 'Phase: plan — started — 2026-12-04'
assert_eq "${CODE}" "0" "duplicate started skipped, exit 0, notice on stderr: exit 0"
assert_has "${ERR}" "skipped: duplicate started" "duplicate started skipped, exit 0, notice on stderr: notice"
assert_same_file "${SPEC_DIR}/progress.md" "${TMP}/before.md" "duplicate started skipped, exit 0, notice on stderr: nothing appended"
run_sdd progress add "${SPEC_DIR}" 'Phase: plan — complete — 2026-12-04'
run_sdd progress add "${SPEC_DIR}" 'Phase: plan — started — 2026-12-05'
assert_eq "$(tail -n 1 "${SPEC_DIR}/progress.md")" 'Phase: plan — started — 2026-12-05' "started after a complete line is not a duplicate"

# --- missing progress.md is created with the identity line
rm -f "${SPEC_DIR}/progress.md"
run_sdd progress add "${SPEC_DIR}" 'Phase: specify — started — 2026-12-04'
assert_eq "${CODE}" "0" "missing progress.md created with identity line: exit 0"
assert_eq "$(cat "${SPEC_DIR}/progress.md" 2>/dev/null)" "${IDENTITY_099}"$'\n''Phase: specify — started — 2026-12-04' \
  "missing progress.md created with identity line"

# --- missing spec dir: exit 1, nothing created
run_sdd progress add "${TMP}/docs/specs/098-nope" 'Phase: plan — started — 2026-12-04'
assert_eq "${CODE}" "1" "missing spec dir exits 1"
assert_eq "$([[ -e "${TMP}/docs/specs/098-nope" ]] && echo created || echo absent)" "absent" "missing spec dir: nothing created"

# --- lint progress: valid 031 fixtures, bad fixture
LINT_BAD=0
for f in normal finished reopened stale_handoff crlf identity_only long_tail; do
  run_sdd lint progress "${HOOK_FIX}/progress_${f}.md"
  [[ "${CODE}" -eq 0 ]] || { LINT_BAD=$((LINT_BAD + 1)); echo "    lint rejected progress_${f}.md: ${OUT}"; }
done
assert_eq "${LINT_BAD}" "0" "all valid 031 fixtures lint clean"
run_sdd lint progress "${ROOT}/docs/specs/031-per-spec-progress-handoff/progress.md"
assert_eq "${CODE}" "0" "031's own progress.md lints clean"
run_sdd lint progress "${HOOK_FIX}/progress_bad_line.md"
assert_eq "${CODE}" "1" "bad_line fixture lint exits 1"
assert_has "${OUT}" "progress_bad_line.md:3:" "bad_line fixture lint names line number"
printf 'not the identity line\nPhase: plan — started — 2026-12-04\n' > "${TMP}/noident.md"
run_sdd lint progress "${TMP}/noident.md"
assert_eq "${CODE}" "1" "lint progress: first line must be the identity line"
assert_has "${OUT}" "noident.md:1:" "lint progress: identity violation names line 1"

# --- progress_check_line (library): exact mode and template mode
CHECK_BAD=0
for l in "${GOOD_LINES[@]}"; do progress_check_line "${l}" >/dev/null || { CHECK_BAD=$((CHECK_BAD + 1)); echo "    rejected good line: ${l}"; }; done
for l in "${BAD_LINES[@]}"; do progress_check_line "${l}" >/dev/null && { CHECK_BAD=$((CHECK_BAD + 1)); echo "    accepted bad line: ${l}"; }; done
assert_eq "${CHECK_BAD}" "0" "progress_check_line accepts every good line and rejects every bad line"
REASON=$(progress_check_line 'Final: nope — x — y')
assert_eq "$([[ -n "${REASON}" ]] && echo reason || echo empty)" "reason" "progress_check_line prints a reason on stdout for a bad line"

TEMPLATES=(
  'Phase: <phase> — started — <date>'
  'Phase: <phase> — complete — <date> — evidence <PASS|FAIL>'
  'Task <task-id>: complete — commits <sha>..<sha> — tests: <result>'
  'Wave <n>: <check|complete> — <detail>'
  'Ruling: <decision> — <why> — <cost if wrong>'
  'Ruling: spec <PATCH|MINOR|MAJOR> v<X.Y.Z>: <change> — <why> — <cost if wrong>'
  'BLOCKED: <task-id> — <cause> — <action taken>'
  'Fix: <finding-id> — <what> — <test result>'
  'Finding: <summary> — deferred'
  'Handoff: <phase|none> — done: <…> — next: <…> — open: <…|none>'
)
TPL_BAD=0
for l in "${TEMPLATES[@]}"; do
  progress_check_line --template "${l}" >/dev/null || { TPL_BAD=$((TPL_BAD + 1)); echo "    template mode rejected: ${l}"; }
  progress_check_line "${l}" >/dev/null && { TPL_BAD=$((TPL_BAD + 1)); echo "    exact mode accepted placeholders: ${l}"; }
done
assert_eq "${TPL_BAD}" "0" "template mode accepts <…> fields"
progress_check_line --template 'Final: <x> — <y>' >/dev/null
assert_eq "$?" "1" "template mode still rejects an unknown prefix"
progress_check_line --template 'Phase: <phase> — started' >/dev/null
assert_eq "$?" "1" "template mode still rejects a missing field"

# --- usage errors exit 2
run_sdd progress;                                   assert_eq "${CODE}" "2" "usage error exits 2: no arguments"
run_sdd progress add "${SPEC_DIR}";                 assert_eq "${CODE}" "2" "usage error exits 2: line missing"
run_sdd progress remove "${SPEC_DIR}" 'Phase: plan — started — 2026-12-04'
assert_eq "${CODE}" "2" "usage error exits 2: unknown progress action"
run_sdd progress add "${SPEC_DIR}" a b;             assert_eq "${CODE}" "2" "usage error exits 2: extra argument"

# --- appending to a file that lacks a trailing newline keeps both lines whole
new_tmp; NL_SPEC="${TMP}/docs/specs/099-sample"; mkdir -p "${NL_SPEC}"
printf '%s\nPhase: plan — started — 2026-12-04' "${IDENTITY_099}" > "${NL_SPEC}/progress.md"
run_sdd progress add "${NL_SPEC}" 'Phase: plan — complete — 2026-12-04'
assert_eq "${CODE}" "0" "progress add to a file without a trailing newline: exit 0"
assert_eq "$(tail -n 2 "${NL_SPEC}/progress.md")" $'Phase: plan — started — 2026-12-04\nPhase: plan — complete — 2026-12-04' "progress add to a file without a trailing newline: lines stay separate"
run_sdd lint progress "${NL_SPEC}/progress.md"
assert_eq "${CODE}" "0" "progress add to a file without a trailing newline: file lints clean"

summarize

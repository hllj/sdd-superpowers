#!/usr/bin/env bash
# tests/cli/test_sdd_status.sh — `sdd status` (spec 032 T2). Output injected into skills: always exit 0.
set -uo pipefail  # intentionally omits -e: assertions run commands that fail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"

echo "--- test_sdd_status.sh ---"

new_repo 032-feat
SDD_CWD="${REPO}"
NONE_FORMAT=$'Spec: none\nPhase: none\nHandoff: none\nNext: none'

# status_next_for <progress lines…>: rewrites 032-feat's progress.md, runs `sdd status`, sets NEXT to the Next: value.
status_next_for() {
  add_spec 032-feat "$@"
  run_sdd status
  NEXT=$(printf '%s\n' "${OUT}" | sed -n 's/^Next: //p')
}
line_n() { printf '%s\n' "${OUT}" | sed -n "${1}p"; }

# review — complete with no evidence field is not a Resume Table row (only evidence PASS and FAIL are)
status_next_for 'Phase: review — complete — 2026-12-04'
assert_eq "${NEXT}" "unknown" "review complete without an evidence field: Next is unknown"

# --- Status Format
add_spec 032-feat \
  'Phase: plan — started — 2026-12-03' \
  'Handoff: plan — done: spec approved — next: write the plan — open: none'
run_sdd status
assert_eq "${CODE}" "0" "status prints 4-line format: exit 0"
assert_eq "$(printf '%s\n' "${OUT}" | wc -l | tr -d ' ')" "4" "status prints 4-line format: exactly 4 lines"
assert_eq "$(line_n 1 | sed -n 's#^Spec: .*\(docs/specs/032-feat\)$#\1#p')" "docs/specs/032-feat" "status prints 4-line format: Spec line names the active spec dir"
assert_eq "$(line_n 2)" "Phase: plan — started — 2026-12-03" "status prints 4-line format: Phase line"
assert_eq "$(line_n 3)" "Handoff: plan — done: spec approved — next: write the plan — open: none" "status prints 4-line format: Handoff line"
assert_eq "$(line_n 4)" "Next: sdd-plan" "status prints 4-line format: Next line"

# --- Resume Table, one fixture per row
ROW_BAD=0
check_row() { # <expected> <progress lines…>
  local expected="$1"; shift
  status_next_for "$@"
  [[ "${NEXT}" == "${expected}" && "${CODE}" -eq 0 ]] || { ROW_BAD=$((ROW_BAD + 1)); echo "    expected Next '${expected}', got '${NEXT}' (exit ${CODE}) for: $*"; }
}
check_row sdd-brainstorm 'Phase: brainstorm — started — 2026-12-01'
check_row sdd-specify    'Phase: specify — started — 2026-12-01'
check_row sdd-plan       'Phase: plan — started — 2026-12-01'
check_row sdd-execute    'Phase: execute — started — 2026-12-01'
check_row sdd-review     'Phase: review — started — 2026-12-01'
check_row finishing-a-development-branch 'Phase: finish — started — 2026-12-01'
check_row sdd-specify    'Phase: brainstorm — started — 2026-12-01' 'Phase: brainstorm — complete — 2026-12-01'
check_row sdd-execute    'Phase: plan — complete — 2026-12-01'
check_row sdd-review     'Phase: execute — complete — 2026-12-01'
check_row sdd-execute    'Phase: review — complete — 2026-12-01 — evidence FAIL'
check_row finishing-a-development-branch 'Phase: review — complete — 2026-12-01 — evidence PASS'
check_row none           'Phase: finish — complete — 2026-12-01'
assert_eq "${ROW_BAD}" "0" "each Resume Table row maps to Next"

# --- specify complete: Type decides
add_spec 032-feat 'Phase: specify — complete — 2026-12-01'
printf '# Spec\n\n**Status:** Approved\n**Type:** bounded\n' > "${SPEC}/spec.md"
run_sdd status
assert_eq "$(line_n 4)" "Next: sdd-execute (Native)" "specify complete with Type bounded → sdd-execute (Native)"
printf '# Spec\n\n**Status:** Approved\n**Type:** architectural\n' > "${SPEC}/spec.md"
run_sdd status
assert_eq "$(line_n 4)" "Next: sdd-plan" "specify complete with Type architectural → sdd-plan"
printf '# Spec\n\n**Status:** Approved\n' > "${SPEC}/spec.md"
run_sdd status
assert_eq "$(line_n 4)" "Next: sdd-plan" "specify complete without Type → sdd-plan"
rm -f "${SPEC}/spec.md"
run_sdd status
assert_eq "$(line_n 4)" "Next: sdd-plan" "specify complete without spec.md → sdd-plan"

# --- stale handoff
add_spec 032-feat \
  'Phase: plan — started — 2026-12-03' \
  'Handoff: plan — done: a — next: b — open: none' \
  'Phase: plan — complete — 2026-12-03'
run_sdd status
assert_eq "$(line_n 3)" "Handoff: stale — plan — done: a — next: b — open: none" "stale handoff marked stale"

# --- no active spec: always exit 0 with the none format
new_tmp; NOSDD="${TMP}"
SDD_CWD="${NOSDD}" run_sdd status
assert_eq "${CODE}" "0" "status outside SDD project exits 0 with Spec: none: exit 0"
assert_eq "${OUT}" "${NONE_FORMAT}" "status outside SDD project exits 0 with Spec: none"

new_repo; add_spec 031-old 'Phase: plan — started — 2026-12-03'; add_spec 032-feat 'Phase: plan — started — 2026-12-03'
SDD_CWD="${REPO}" run_sdd status    # branch master, spec dirs exist
assert_eq "${CODE}" "0" "master branch → Spec: none despite spec dirs: exit 0"
assert_eq "${OUT}" "${NONE_FORMAT}" "master branch → Spec: none despite spec dirs"

g checkout -q -b 040-other
SDD_CWD="${REPO}" run_sdd status
assert_eq "${CODE}" "0" "numbered branch without dir → Spec: none: exit 0"
assert_eq "${OUT}" "${NONE_FORMAT}" "numbered branch without dir → Spec: none"
g checkout -q -b 031-old-work
SDD_CWD="${REPO}" run_sdd status
assert_eq "$(printf '%s\n' "${OUT}" | sed -n '1p' | sed -n 's#^Spec: .*\(docs/specs/031-old\)$#\1#p')" "docs/specs/031-old" "branch number selects the matching spec dir: 031"

new_repo 032-feat; SDD_CWD="${REPO}"
add_spec 032-feat
run_sdd status
assert_eq "$(line_n 4)" "Next: unknown" "identity-only → Next unknown"
rm -f "${SPEC}/progress.md"
run_sdd status
assert_eq "${CODE}" "0" "no progress.md → exit 0"
assert_eq "$(line_n 4)" "Next: unknown" "no progress.md → Next unknown"
assert_eq "$(line_n 2)" "Phase: none" "no progress.md → Phase none"
add_spec 032-feat 'Phase: bogus — started — 2026-12-01'
run_sdd status
assert_eq "${CODE}" "0" "unrecognised phase → exit 0"
assert_eq "$(line_n 4)" "Next: unknown" "unrecognised phase → Next unknown"

add_spec 032-feat 'Phase: finish — complete — 2026-12-04'
run_sdd status
assert_eq "$(line_n 4)" "Next: none" "finished → Next none"
assert_eq "$(line_n 1 | sed -n 's#^Spec: .*\(docs/specs/032-feat\)$#\1#p')" "docs/specs/032-feat" "finished → Spec line still names the spec"

# --- usage and performance
run_sdd status extra
assert_eq "${CODE}" "2" "status with an argument exits 2"
{ printf '%s\n' "${IDENTITY_099}"
  for i in $(seq 1 1990); do printf 'Ruling: line %s — reason — cost if wrong: none\n' "${i}"; done
  printf 'Phase: execute — complete — 2026-12-04\n'
} > "${SPEC}/progress.md"
T0=$(date +%s%N); run_sdd status; T1=$(date +%s%N)
MS=$(( (T1 - T0) / 1000000 ))
assert_eq "$([[ "${MS}" -lt 1000 && "${CODE}" -eq 0 ]] && echo fast || echo "slow ${MS}ms exit ${CODE}")" "fast" "2000-line progress under 1s"
assert_eq "$(line_n 4)" "Next: sdd-review" "2000-line progress: Next from the last Phase line"

summarize

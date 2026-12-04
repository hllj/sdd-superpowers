#!/usr/bin/env bash
# tests/hooks/test_progress_contracts.sh — structural contracts for feature 031 (progress log)
set -uo pipefail  # intentionally omits -e: assertions run commands that may fail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
FIX="$SCRIPT_DIR/fixtures"

echo "--- test_progress_contracts.sh ---"

has()   { if grep -qE -- "$2" "${ROOT}/$1" 2>/dev/null; then assert_eq yes yes "$3"; else assert_eq "no match: $2" match "$3"; fi; }
hasi()  { if grep -qEi -- "$2" "${ROOT}/$1" 2>/dev/null; then assert_eq yes yes "$3"; else assert_eq "no match: $2" match "$3"; fi; }
hasf()  { if grep -qF -- "$2" "${ROOT}/$1" 2>/dev/null; then assert_eq yes yes "$3"; else assert_eq "no match: $2" match "$3"; fi; }
lacks() { if grep -qE -- "$2" "${ROOT}/$1" 2>/dev/null; then assert_eq "matched: $2" none "$3"; else assert_eq yes yes "$3"; fi; }
# Same checks against a text value instead of a file.
text_has()  { if printf '%s\n' "$1" | grep -qE -- "$2"; then assert_eq yes yes "$3"; else assert_eq "no match: $2" match "$3"; fi; }
text_hasf() { if printf '%s\n' "$1" | grep -qF -- "$2"; then assert_eq yes yes "$3"; else assert_eq "no match: $2" match "$3"; fi; }

# --- Grammar validator (test-local, not production code) --------------------------
# Spec 031 Design and Contracts. A <...> placeholder counts as a field value.
PH='<[^>]+>'
PHASE_ENUM='brainstorm|specify|plan|execute|review|finish'
DATE_RE="^([0-9]{4}-[0-9]{2}-[0-9]{2}|${PH})$"
ID_RE="^([A-Za-z0-9.-]+|${PH})$"
SHA_RE="([0-9a-f]{4,40}|${PH})"

# valid_progress_line <line>: exit 0 iff the line matches the grammar of one of the eight prefixes.
valid_progress_line() {
  local line="$1" body="" sep=$'\x1f' task_re wave_re spec_re f
  local -a fld=()
  task_re='^Task ([A-Za-z0-9.-]+|<[^>]+>): (.*)$'
  wave_re='^Wave ([0-9]+|<[^>]+>): (.*)$'
  spec_re="^spec ((PATCH|MINOR|MAJOR)|${PH}) v([0-9]+\\.[0-9]+\\.[0-9]+|${PH}): .+\$"
  local kind=""
  if [[ "$line" == "Phase: "* ]]; then kind=Phase; body="${line#Phase: }"
  elif [[ "$line" =~ $task_re ]]; then kind=Task; body="${BASH_REMATCH[2]}"
  elif [[ "$line" =~ $wave_re ]]; then kind=Wave; body="${BASH_REMATCH[2]}"
  elif [[ "$line" == "Ruling: "* ]]; then kind=Ruling; body="${line#Ruling: }"
  elif [[ "$line" == "BLOCKED: "* ]]; then kind=BLOCKED; body="${line#BLOCKED: }"
  elif [[ "$line" == "Fix: "* ]]; then kind=Fix; body="${line#Fix: }"
  elif [[ "$line" == "Finding: "* ]]; then kind=Finding; body="${line#Finding: }"
  elif [[ "$line" == "Handoff: "* ]]; then kind=Handoff; body="${line#Handoff: }"
  else return 1
  fi
  body="${body// — /${sep}}"
  IFS="${sep}" read -r -a fld <<< "$body"
  for f in "${fld[@]}"; do [[ -n "${f// /}" ]] || return 1; done
  case "$kind" in
    Phase)
      [[ "${#fld[@]}" -eq 3 || "${#fld[@]}" -eq 4 ]] || return 1
      [[ "${fld[0]}" =~ ^(${PHASE_ENUM}|${PH})$ ]] || return 1
      [[ "${fld[1]}" =~ ^(started|complete|${PH})$ ]] || return 1
      [[ "${fld[2]}" =~ $DATE_RE ]] || return 1
      if [[ "${#fld[@]}" -eq 4 ]]; then [[ "${fld[3]}" =~ ^evidence\ (PASS|FAIL|${PH})$ ]] || return 1; fi
      ;;
    Task)
      [[ "${#fld[@]}" -eq 3 ]] || return 1
      [[ "${fld[0]}" == "complete" ]] || return 1
      [[ "${fld[1]}" =~ ^commits\ ${SHA_RE}\.\.${SHA_RE}$ ]] || return 1
      [[ "${fld[2]}" == "tests: "?* ]] || return 1
      ;;
    Wave)
      [[ "${#fld[@]}" -eq 2 ]] || return 1
      [[ "${fld[0]}" =~ ^(check|complete|${PH})$ ]] || return 1
      ;;
    Ruling)
      [[ "${#fld[@]}" -eq 3 ]] || return 1
      if [[ "${fld[0]}" == "spec "* ]]; then [[ "${fld[0]}" =~ $spec_re ]] || return 1; fi
      ;;
    BLOCKED)
      [[ "${#fld[@]}" -eq 3 ]] || return 1
      [[ "${fld[0]}" =~ $ID_RE ]] || return 1
      ;;
    Fix)
      [[ "${#fld[@]}" -eq 3 ]] || return 1
      [[ "${fld[0]}" =~ $ID_RE ]] || return 1
      ;;
    Finding)
      [[ "${#fld[@]}" -eq 2 ]] || return 1
      [[ "${fld[1]}" =~ ^(deferred|noted|${PH})$ ]] || return 1
      ;;
    Handoff)
      [[ "${#fld[@]}" -eq 4 ]] || return 1
      [[ "${fld[0]}" =~ ^(${PHASE_ENUM}|none|${PH})$ ]] || return 1
      [[ "${fld[1]}" == "done: "?* ]] || return 1
      [[ "${fld[2]}" == "next: "?* ]] || return 1
      [[ "${fld[3]}" == "open: "?* ]] || return 1
      ;;
  esac
  return 0
}

# progress_file_valid <file>: identity line first, every later line blank or valid. Prints offenders.
progress_file_valid() {
  local file="$1" n=0 line ok=0 first_re='^# SDD progress — spec: docs/specs/[0-9]+-[a-z0-9-]+/$'
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    n=$((n + 1))
    if [[ "$n" -eq 1 ]]; then
      [[ "$line" =~ $first_re ]] || { echo "line 1 is not the identity line: $line"; ok=1; }
      continue
    fi
    [[ -z "${line// /}" ]] && continue
    valid_progress_line "$line" || { echo "line ${n} violates grammar: $line"; ok=1; }
  done < "$file"
  [[ "$n" -ge 1 ]] || { echo "empty file"; return 1; }
  return "$ok"
}

# Backticked line templates in the "### Progress lines" subsection of a reference.md.
# Only strings that start with a known prefix and contain a field separator count as templates.
progress_lines_section() {
  awk '/^### Progress lines[[:space:]]*$/ {f=1; next} f && /^#{1,3} / {exit} f' "${ROOT}/$1" 2>/dev/null
}
extract_templates() {
  progress_lines_section "$1" | grep -o '`[^`]*`' | sed 's/^`//; s/`$//' \
    | grep -E '^(Phase:|Task |Wave |Ruling:|BLOCKED:|Fix:|Finding:|Handoff:)' | grep -F ' — ' || true
}

# ===== Story 1: grammar and identity =====

# AC-1.4: positive controls, every prefix with a concrete example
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
GOOD_FAIL=0
for l in "${GOOD_LINES[@]}"; do valid_progress_line "$l" || { GOOD_FAIL=$((GOOD_FAIL + 1)); echo "    grammar rejected a good line: $l"; }; done
assert_eq "$GOOD_FAIL" "0" "grammar check accepts a good line for every prefix"

# AC-1.4 negative: each of these must be rejected, so the validator cannot pass vacuously
BAD_LINES=(
  'Final: fixed AC-1.1 — wrong prefix — ok'
  'Phase: bogus — started — 2026-12-04'
  'Phase: plan — started — 12/04/2026'
  'Phase: plan — started'
  'Phase: plan — started — 2026-12-04 — evidence MAYBE'
  'Task T1: complete — commits abc1234 — tests: ok'
  'Wave x: check — detail'
  'Ruling: only one field'
  'Ruling: spec HUGE v1.0.0: change — why — cost'
  'BLOCKED: T1 — cause'
  'Fix: AC-1 — what'
  'Finding: summary — maybe'
  'Handoff: execute — done: a — next: b'
  'Handoff: execute — a — b — c'
)
BAD_ACCEPTED=0
for l in "${BAD_LINES[@]}"; do
  if valid_progress_line "$l"; then BAD_ACCEPTED=$((BAD_ACCEPTED + 1)); echo "    grammar accepted a bad line: $l"; fi
done
assert_eq "$BAD_ACCEPTED" "0" "grammar check rejects bad lines for every prefix"

# AC-1.4: spec 031's own progress.md passes
OUT_031=$(progress_file_valid "${ROOT}/docs/specs/031-per-spec-progress-handoff/progress.md")
assert_eq "$?" "0" "grammar check passes 031 progress.md"
[[ -z "$OUT_031" ]] || echo "$OUT_031" | sed 's/^/    /'

# AC-1.4 negative: the bad fixture is rejected, and the good fixtures are accepted
progress_file_valid "$FIX/progress_bad_line.md" >/dev/null
assert_eq "$?" "1" "grammar check rejects bad fixture line"
BAD_FIX_LINE=$(progress_file_valid "$FIX/progress_bad_line.md")
assert_contains "$BAD_FIX_LINE" "Final:" "grammar check names the offending Final: line"
FIX_BAD=0
for f in normal stale_handoff finished reopened identity_only crlf long_tail; do
  progress_file_valid "$FIX/progress_${f}.md" >/dev/null || FIX_BAD=$((FIX_BAD + 1))
done
assert_eq "$FIX_BAD" "0" "grammar check accepts every well-formed fixture"

# AC-1.1: brainstorm and specify create the identity line
for s in sdd-brainstorm sdd-specify; do
  hasf "skills/${s}/reference.md" '# SDD progress — spec: docs/specs/NNN-slug/' \
    "AC-1.1: ${s} creates the identity line"
done

# AC-1.3 and FR-5: every writer has a ### Progress lines subsection whose templates match the grammar
WRITERS="sdd-brainstorm sdd-specify sdd-plan sdd-execute sdd-review receiving-code-review finishing-a-development-branch sdd-spec-update session-wrap"
for s in $WRITERS; do
  has "skills/${s}/reference.md" '^### Progress lines' "writer ${s} reference.md has ### Progress lines"
done
for s in $WRITERS; do
  TEMPLATES=$(extract_templates "skills/${s}/reference.md")
  if [[ -z "$TEMPLATES" ]]; then
    assert_eq "no templates found" "at least one valid template" "writer templates match grammar: ${s}"
    continue
  fi
  T_BAD=0
  while IFS= read -r tpl; do
    valid_progress_line "$tpl" || { T_BAD=$((T_BAD + 1)); echo "    template violates grammar: $tpl"; }
  done <<< "$TEMPLATES"
  assert_eq "$T_BAD" "0" "writer templates match grammar: ${s}"
done

# ===== Story 2: rename =====

# AC-2.1: no whole-word "ledger" left, excluding this file (it names the word on purpose)
LEFT=$(cd "$ROOT" && grep -rniw --exclude=test_progress_contracts.sh ledger \
  skills agents scripts hooks tests README.md docs/contributing.md 2>/dev/null | cut -c1-120)
assert_empty "$LEFT" "rename: no whole-word ledger in skills/ agents/ scripts/ hooks/ tests/ README.md docs/contributing.md"

# AC-2.2 and AC-2.3: spec 030's log moved and finished
D030="docs/specs/030-lean-parallel-evidence-pipeline"
OLD_NAME="ledger.md"
if [[ -f "${ROOT}/${D030}/progress.md" && ! -e "${ROOT}/${D030}/${OLD_NAME}" ]]; then
  assert_eq yes yes "030 progress.md exists, ${OLD_NAME} absent"
else
  assert_eq "progress.md=$([[ -f "${ROOT}/${D030}/progress.md" ]] && echo present || echo missing) old=$([[ -e "${ROOT}/${D030}/${OLD_NAME}" ]] && echo present || echo absent)" \
    "progress.md present, old file absent" "030 progress.md exists, ${OLD_NAME} absent"
fi
HIST=$(cd "$ROOT" && git log --follow --format=%H -- "${D030}/progress.md" 2>/dev/null | grep -c '^0bf2c7b')
assert_eq "$HIST" "1" "030 progress.md: git log --follow reaches the original 030 commit 0bf2c7b"

ORIG030=$(cd "$ROOT" && git show "0bf2c7b:${D030}/${OLD_NAME}" 2>/dev/null)
NEW030=$(cat "${ROOT}/${D030}/progress.md" 2>/dev/null)
ORIG_N=$(printf '%s\n' "$ORIG030" | wc -l | tr -d ' ')
HEAD_PART=$(printf '%s\n' "$NEW030" | head -n "$ORIG_N")
LAST_LINE=$(printf '%s\n' "$NEW030" | grep -v '^[[:space:]]*$' | tail -1)
FIRST_LINE=$(printf '%s\n' "$NEW030" | head -1)
assert_eq "$FIRST_LINE" "# SDD ledger — plan: docs/specs/030-lean-parallel-evidence-pipeline/plan.md" \
  "030 progress.md: first line is the legacy identity line, unchanged"
assert_eq "$LAST_LINE" "Phase: finish — complete — 2026-12-04" \
  "030 progress.md: ends with the finish line"
assert_eq "$([[ -n "$ORIG030" && "$HEAD_PART" == "$ORIG030" ]] && echo unchanged || echo changed)" "unchanged" \
  "030 progress.md: every former line unchanged and in order"
assert_eq "$(printf '%s\n' "$NEW030" | wc -l | tr -d ' ')" "$((ORIG_N + 1))" \
  "030 progress.md: exactly one line appended"

# AC-2.5: version 5.0.0 and the breaking rename entry
assert_eq "$(jq -r .version "${ROOT}/.claude-plugin/plugin.json" 2>/dev/null)" "5.0.0" \
  "versions are 5.0.0 in plugin.json"
assert_eq "$(jq -r '.plugins[0].version // .version' "${ROOT}/.claude-plugin/marketplace.json" 2>/dev/null)" "5.0.0" \
  "versions are 5.0.0 in marketplace.json"
CL_500=$(awk '/^## \[5\.0\.0\]/ {f=1; next} f && /^## \[/ {exit} f' "${ROOT}/CHANGELOG.md" 2>/dev/null)
text_has "$CL_500" '^### BREAKING' "CHANGELOG has 5.0.0 entry with a BREAKING section"
text_has "$CL_500" "${OLD_NAME}.*progress\\.md" "CHANGELOG 5.0.0 breaking item names ${OLD_NAME} -> progress.md"

# ===== Story 3: phase skills record transitions =====

# AC-3.1: started and complete templates in each phase skill
for s in sdd-brainstorm sdd-specify sdd-plan sdd-execute sdd-review; do
  P="${s#sdd-}"
  SEC=$(progress_lines_section "skills/${s}/reference.md")
  text_has "$SEC" "Phase: (<phase>|${P}) — started — <date>" "AC-3.1: ${s} has the Phase started template"
  text_has "$SEC" "Phase: (<phase>|${P}) — complete — <date>" "AC-3.1: ${s} has the Phase complete template"
done

# AC-3.2: no duplicate started, stated once in routing.md and in the execute progress lines
hasi skills/sdd-workflow/routing.md 'already .*started' "no duplicate started rule: routing.md shared rule"
text_has "$(progress_lines_section skills/sdd-execute/reference.md | tr 'A-Z' 'a-z')" 'already .*started' \
  "no duplicate started rule: sdd-execute reference.md Progress lines"

# AC-3.3: re-entry writes started
hasi skills/sdd-workflow/routing.md 're-?entr' "re-entry writes started: routing.md names re-entry"
hasi skills/sdd-workflow/routing.md 're-?entr.*started|started.*re-?entr' "re-entry writes started: re-entry rule says started"

# AC-3.4: review completion carries the evidence result
hasf skills/sdd-review/reference.md 'Phase: review — complete — <date> — evidence <PASS|FAIL>' \
  "review complete with evidence"

# AC-3.5: finishing appends finish only on merge or PR
FIN=$(progress_lines_section skills/finishing-a-development-branch/reference.md)
text_hasf "$FIN" 'Phase: finish — complete — <date>' "finishing appends the finish line template"
text_has "$FIN" '[Mm]erge' "finishing appends finish only on merge/PR: merge named"
text_has "$FIN" '(PR|pull request)' "finishing appends finish only on merge/PR: PR named"
text_has "$FIN" '[Kk]eep.*[Dd]iscard|[Dd]iscard.*[Kk]eep' "finishing appends finish only on merge/PR: keep and discard append nothing"

# AC-3.6: spec-update writes a Ruling in the spec form and no Phase line
SU=$(progress_lines_section skills/sdd-spec-update/reference.md)
text_hasf "$SU" 'Ruling: spec <PATCH|MINOR|MAJOR> v<X.Y.Z>: <change> — <why> — <cost if wrong>' \
  "spec-update Ruling form"
SU_PHASE=$(extract_templates skills/sdd-spec-update/reference.md | grep '^Phase:' || true)
SU_ANY=$(extract_templates skills/sdd-spec-update/reference.md)
assert_eq "$([[ -n "$SU_ANY" && -z "$SU_PHASE" ]] && echo ok || echo "templates=${SU_ANY:+some} phase=${SU_PHASE:+present}")" "ok" \
  "spec-update: templates exist and none is a Phase line"

# AC-3.7: Fix:/Finding: replace the Final: lines
lacks skills/sdd-review/reference.md 'Final: fixed' "Fix:/Finding: replace Final: lines: no Final: fixed in sdd-review"
lacks skills/sdd-review/reference.md 'Final: minor' "Fix:/Finding: replace Final: lines: no Final: minor in sdd-review"
hasf skills/sdd-review/reference.md 'Fix: <finding-id> — <what> — <test result>' "sdd-review reference has the Fix: template"
hasf skills/sdd-review/reference.md 'Finding: <summary> — deferred' "sdd-review reference has the Finding: deferred template"
hasf skills/receiving-code-review/reference.md 'Fix: <finding-id> — <what> — <test result>' "receiving-code-review reference has the Fix: template"
hasf skills/receiving-code-review/reference.md 'Finding: <summary> — deferred' "receiving-code-review reference has the Finding: deferred template"

# AC-3.8: BLOCKED line when an implementer reports BLOCKED or NEEDS_CONTEXT
hasf skills/sdd-execute/reference.md 'BLOCKED: <task-id> — <cause> — <action taken>' "BLOCKED line template in sdd-execute reference"
text_has "$(progress_lines_section skills/sdd-execute/reference.md)" 'NEEDS_CONTEXT' \
  "BLOCKED line on BLOCKED/NEEDS_CONTEXT: both statuses covered in Progress lines"

# AC-3.9: only the controller writes progress.md
has agents/implementer.md 'Never write docs/specs/\*/progress\.md' "implementer never writes progress.md"
hasi skills/sdd-execute/reference.md 'only the controller' "only the controller writes: sdd-execute reference"
SDD_TEXT=$(cat "${ROOT}/skills/subagent-driven-development/SKILL.md" "${ROOT}/skills/subagent-driven-development/reference.md" 2>/dev/null)
text_has "$SDD_TEXT" 'progress\.md' "only the controller writes: subagent-driven-development mentions progress.md"

# ===== Story 4: resume routing =====
RT=skills/sdd-workflow/routing.md
hasf "$RT" 'Resuming spec NNN at phase <X>; next: <Y>' "workflow resume announcement"
has "$RT" '^#+ .*Resume from progress' "workflow routing has a Resume from progress section"
has "$RT" 'started.*skill for phase' "Resume Table row: <X> started -> the skill for phase X"
has "$RT" 'brainstorm — complete.*sdd-specify' "Resume Table row: brainstorm complete -> sdd-specify"
has "$RT" 'specify — complete.*sdd-plan' "Resume Table row: specify complete -> sdd-plan"
has "$RT" 'specify — complete.*sdd-execute' "Resume Table row: specify complete -> sdd-execute for bounded"
has "$RT" 'plan — complete.*sdd-execute' "Resume Table row: plan complete -> sdd-execute"
has "$RT" 'execute — complete.*sdd-review' "Resume Table row: execute complete -> sdd-review"
has "$RT" 'evidence FAIL.*sdd-execute' "Resume Table row: evidence FAIL -> sdd-execute"
has "$RT" 'evidence PASS.*finishing-a-development-branch' "Resume Table row: evidence PASS -> finishing-a-development-branch"
has "$RT" 'finish — complete.*(none|no announcement)' "Resume Table row: finish complete -> none"
# Level-aware: from the Resume heading to the next heading of the same or a higher level.
RESUME_SEC=$(awk '/^#+ .*Resume from progress/ {match($0, /^#+/); lvl=RLENGTH; f=1; next}
                  f && /^#+ / {match($0, /^#+/); if (RLENGTH <= lvl) exit} f' "${ROOT}/${RT}" 2>/dev/null)
text_has "$RESUME_SEC" '[Pp]ropose' "resume proposes a skill"
text_has "$RESUME_SEC" '[Ss]kip.*classif|without .*classif|no .*classif' "resume skips classification"

# ===== Story 6: session-wrap =====
SW_TEXT=$(cat "${ROOT}/skills/session-wrap/SKILL.md" "${ROOT}/skills/session-wrap/reference.md" 2>/dev/null)
text_has "$SW_TEXT" '\*\*Handoff:\*\*' "session-wrap Handoff group"
text_hasf "$SW_TEXT" 'Handoff: <phase|none> — done: <…> — next: <…> — open: <…|none>' "session-wrap Handoff group: drafted line form"
text_has "$SW_TEXT" 'finish — complete' "session-wrap finished suppression: names finish complete"
text_has "$SW_TEXT" '[Ss]uppress' "session-wrap finished suppression: suppresses the group"
text_hasf "$SW_TEXT" 'git diff HEAD -- ' "session-wrap this-session rule: git diff HEAD"
text_has "$SW_TEXT" 'handoff written' "session-wrap summary words: handoff written"
text_has "$SW_TEXT" 'handoff skipped' "session-wrap summary words: handoff skipped"
SW_WORDS=$(wc -w < "${ROOT}/skills/session-wrap/SKILL.md" 2>/dev/null | tr -d ' ')
assert_eq "$([[ -n "$SW_WORDS" && "$SW_WORDS" -le 500 ]] && echo ok || echo "words=${SW_WORDS}")" "ok" \
  "session-wrap SKILL.md is at most 500 words"
has skills/session-wrap/reference.md '.' "session-wrap reference.md exists and is not empty"

# ===== Review fix pass =====
# I1: resume reachable from SKILL.md before classification
WF_RESUME=$(grep -n 'Resume from progress' "${ROOT}/skills/sdd-workflow/SKILL.md" 2>/dev/null | head -1 | cut -d: -f1)
WF_CLASSIFY=$(grep -n '^## Classify First' "${ROOT}/skills/sdd-workflow/SKILL.md" 2>/dev/null | head -1 | cut -d: -f1)
assert_eq "$([[ -n "$WF_RESUME" && -n "$WF_CLASSIFY" && "$WF_RESUME" -ge "$WF_CLASSIFY" ]] && echo ok || echo "resume=${WF_RESUME:-none} classify=${WF_CLASSIFY:-none}")" "ok" \
  "I1: sdd-workflow SKILL.md names 'Resume from progress' at or after the Classify First heading"
WF_RESUME_LINE=$(grep -n 'Resume from progress' "${ROOT}/skills/sdd-workflow/SKILL.md" 2>/dev/null | head -1)
text_has "$WF_RESUME_LINE" 'routing\.md' "I1: resume line references routing.md"
text_has "$WF_RESUME_LINE" 'instead of classifying|before classif' "I1: resume line overrides classification"
WF_W=$(wc -w < "${ROOT}/skills/sdd-workflow/SKILL.md" | tr -d ' ')
assert_eq "$([[ "$WF_W" -le 500 ]] && echo ok || echo "words=${WF_W}")" "ok" "I1: sdd-workflow SKILL.md at most 500 words"

# I2: execute re-entry uses the spec rule (last Phase line), in both files
EX_PL=$(progress_lines_section skills/sdd-execute/reference.md)
text_has "$EX_PL" 'LAST `Phase:` line is already `Phase: execute — started' "I2: execute reference states the last-Phase-line rule"
text_has "$EX_PL" 're-entry|otherwise' "I2: execute reference appends started on re-entry/otherwise"
lacks skills/sdd-execute/reference.md 'no later execute complete' "I2: execute reference lacks old 'no later execute complete' wording"
RT_RULES=$(awk '/^## Progress log rules/{f=1;next} /^## /{f=0} f' "${ROOT}/skills/sdd-workflow/routing.md")
text_has "$RT_RULES" 'last `Phase:` line is not `<same phase> — started`|last `Phase:` line is not `<phase> — started`' "I2: routing.md re-entry covers any last Phase line that is not <same> started"
if printf '%s\n' "$RT_RULES" | grep -qE 'after its `complete` line|after its complete'; then assert_eq "old wording" none "I2: routing.md lacks 'after its complete line' wording"; else assert_eq yes yes "I2: routing.md lacks 'after its complete line' wording"; fi

# I3: execute complete is written only after verification-before-completion passes
EX_REF="${ROOT}/skills/sdd-execute/reference.md"
EX_STEP5=$(awk '/^## Step 5/{f=1;next} /^## /{f=0} f' "$EX_REF")
EX_VBC=$(grep -n 'verification-before-completion' "$EX_REF" | head -1 | cut -d: -f1)
EX_DONE=$(grep -n 'Phase: execute — complete' "$EX_REF" | tail -1 | cut -d: -f1)
assert_eq "$([[ -n "$EX_VBC" && -n "$EX_DONE" && "$EX_DONE" -gt "$EX_VBC" ]] && echo ok || echo "vbc=${EX_VBC:-none} done=${EX_DONE:-none}")" "ok" \
  "I3: execute complete instruction appears after the verification-before-completion step"
text_has "$(printf '%s\n' "$EX_STEP5" | grep 'Phase: execute — complete')" '[Oo]nly after .*verification' "I3: Step 5 says execute complete is written only after verification passes"
EARLY=$(grep -n 'Phase: execute — complete' "$EX_REF" | head -1)
text_has "$EARLY" 'Step 5|only after verification|never earlier' "I3: any earlier mention of execute complete defers to Step 5"

# I4: session-wrap mines progress lines for memory and lesson candidates (AC-6.5)
sec() { awk -v h="$2" 'index($0,h)==1{f=1;next} f && /^#{1,3} /{exit} f' "${ROOT}/$1" 2>/dev/null; }
QM=$(sec skills/session-wrap/SKILL.md '## Quick Mode')
MP=$(sec skills/session-wrap/reference.md '### Memory Phase')
LP=$(sec skills/session-wrap/reference.md '### Lesson Phase')
for name in "Quick Mode" "Memory Phase" "Lesson Phase"; do
  case "$name" in "Quick Mode") body="$QM" ;; "Memory Phase") body="$MP" ;; *) body="$LP" ;; esac
  for tag in 'Ruling:' 'BLOCKED:' 'Fix:' 'Finding:'; do
    text_hasf "$body" "$tag" "I4: ${name} mines ${tag} lines"
  done
  text_has "$(printf '%s\n' "$body" | grep 'Finding:')" '(memory|lesson).*(candidate|source)|(candidate|source).*(memory|lesson)' "I4: ${name} names progress lines as memory/lesson candidate sources"
done
SW_W=$(wc -w < "${ROOT}/skills/session-wrap/SKILL.md" | tr -d ' ')
assert_eq "$([[ "$SW_W" -le 500 ]] && echo ok || echo "words=${SW_W}")" "ok" "I4: session-wrap SKILL.md at most 500 words"

# C: AC-6.3 / AC-6.4 handoff approval semantics are stated in session-wrap prose
text_has "$SW_TEXT" 'Skip, or Select without it, writes nothing' "AC-6.3: Skip and Select-without-handoff write nothing"
text_has "$SW_TEXT" 'Save all, or Select naming the handoff, appends exactly that line' "AC-6.4: Save all and Select-naming-it append exactly that line"

summarize

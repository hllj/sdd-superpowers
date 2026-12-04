#!/usr/bin/env bash
# tests/hooks/test_pre_bash_merge_evidence_gate.sh
set -uo pipefail  # intentionally omits -e: hook may be absent before T2
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SCRIPT="$PLUGIN_ROOT/scripts/hooks/pre-bash-merge-evidence-gate.sh"

echo "--- test_pre_bash_merge_evidence_gate.sh ---"

TMP=$(mktemp -d); TMP_NOSDD=$(mktemp -d)
trap 'rm -rf "$TMP" "$TMP_NOSDD"' EXIT

git -C "$TMP" init -q -b master
git -C "$TMP" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
mkdir -p "$TMP/docs/specs/030-feat" "$TMP/docs/specs/029-old" "$TMP/docs/specs/0300-big"

make_input() {
  jq -n --arg cwd "$1" --arg cmd "$2" \
    '{"hook_event_name":"PreToolUse","session_id":"t1","cwd":$cwd,
      "tool_name":"Bash","tool_input":{"command":$cmd}}'
}
run() { CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" <<< "$(make_input "$1" "$2")" 2>/dev/null; }
EV="$TMP/docs/specs/030-feat/evidence.md"

# AC-9.2: deny when evidence missing
OUT=$(run "$TMP" "git merge 030-feat")
assert_json_field "$OUT" '.hookSpecificOutput.permissionDecision' "deny" "AC-9.2: deny when evidence.md missing"
assert_contains "$OUT" "030-feat" "AC-9.2: denial names the spec"

# AC-9.3: deny when FAIL
printf '# Evidence\n\n**Status:** FAIL\n' > "$EV"
OUT=$(run "$TMP" "git merge --no-ff 030-feat")
assert_json_field "$OUT" '.hookSpecificOutput.permissionDecision' "deny" "AC-9.3: deny when Status FAIL"

# Review Focus 4: lowercase pass is not PASS
printf '# Evidence\n\nstatus: pass\n' > "$EV"
OUT=$(run "$TMP" "git merge 030-feat")
assert_json_field "$OUT" '.hookSpecificOutput.permissionDecision' "deny" "RF-4: lowercase pass denied"

# AC-9.4: allow when PASS
printf '# Evidence\n\n**Status:** PASS\n' > "$EV"
OUT=$(run "$TMP" "git merge 030-feat")
assert_empty "$OUT" "AC-9.4: allow when Status PASS"
OUT=$(run "$TMP" "git merge origin/030-feat")
assert_empty "$OUT" "RF-1: remote-prefixed source resolves to same spec"

# AC-9.5: unprefixed source allowed
OUT=$(run "$TMP" "git merge chore-release")
assert_empty "$OUT" "AC-9.5: unprefixed branch allowed"

# AC-9.6: legacy spec allowed
OUT=$(run "$TMP" "git merge 029-old")
assert_empty "$OUT" "AC-9.6: spec <=029 allowed"

# Review Focus 5: numeric compare
OUT=$(run "$TMP" "git merge 0300-big")
assert_json_field "$OUT" '.hookSpecificOutput.permissionDecision' "deny" "RF-5: 0300 compared numerically (>=030)"

# Review Focus 1: metacharacters treated literally
rm -f "$TMP/pwned"
OUT=$(run "$TMP" "git merge '030-feat;touch $TMP/pwned'")
[[ -e "$TMP/pwned" ]] && assert_eq executed literal "RF-1: metachar branch treated literally" || assert_eq ok ok "RF-1: metachar branch treated literally"

# AC-9.7 / RF-2: non-main HEAD allowed
rm -f "$EV"
git -C "$TMP" checkout -q -b 031-other
OUT=$(run "$TMP" "git checkout master && git merge 030-feat")
assert_empty "$OUT" "AC-9.7: non-main HEAD allowed (RF-2 compound command)"
git -C "$TMP" checkout -q master

# AC-9.9: non-merge command allowed
OUT=$(run "$TMP" "git status")
assert_empty "$OUT" "AC-9.9: non-merge command allowed"

# AC-9.8: no-op outside SDD project
OUT=$(run "$TMP_NOSDD" "git merge 030-feat")
assert_empty "$OUT" "AC-9.8: silent outside SDD project"

summarize

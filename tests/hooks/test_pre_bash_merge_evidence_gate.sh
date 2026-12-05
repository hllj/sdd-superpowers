#!/usr/bin/env bash
# tests/hooks/test_pre_bash_merge_evidence_gate.sh
# Evidence lives ONLY on the feature branches (committed there); HEAD is master.
set -uo pipefail  # intentionally omits -e: hook may return non-zero paths under test
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SCRIPT="$PLUGIN_ROOT/scripts/hooks/pre-bash-merge-evidence-gate.sh"

echo "--- test_pre_bash_merge_evidence_gate.sh ---"

TMP=$(mktemp -d); TMP_NOSDD=$(mktemp -d); TMP_NOGIT=$(mktemp -d); TMP_MAIN=$(mktemp -d)
trap 'rm -rf "$TMP" "$TMP_NOSDD" "$TMP_NOGIT" "$TMP_MAIN"' EXIT

g() { git -C "$TMP" -c user.email=t@t -c user.name=t "$@"; }
# branch_with <branch> <spec-dir-name> [evidence-text]: branch off master, commit spec (+evidence)
branch_with() {
  g checkout -q -b "$1" master
  mkdir -p "$TMP/docs/specs/$2"
  echo "# Spec" > "$TMP/docs/specs/$2/spec.md"
  g add -A; g commit -q -m "spec $2"
  if [[ -n "${3:-}" ]]; then
    printf '%s\n**SHA:** %s\n' "$3" "$(g rev-parse HEAD)" > "$TMP/docs/specs/$2/evidence.md"
    g add -A; g commit -q -m "evidence $2"
  fi
  g checkout -q master
}

g init -q -b master
mkdir -p "$TMP/docs/specs"; touch "$TMP/docs/specs/.keep"; g add -A; g commit -q -m init

branch_with 030-missing 030-feat
branch_with 030-fail 030-feat '**Status:** FAIL'
branch_with 030-lower 030-feat 'status: pass'
branch_with 030-pass 030-feat '**Status:** PASS'
branch_with 029-old 029-old
branch_with 001-first 001-first
branch_with 001-done 001-done '**Status:** PASS'
branch_with 0300-big 0300-big
branch_with chore-release 000-chore-dir-unused
branch_with 031-nodir 999-unrelated
g update-ref refs/remotes/origin/030-pass 030-pass

# master gains its own 030-feat dir WITHOUT evidence (must not shadow the branch's evidence)
mkdir -p "$TMP/docs/specs/030-feat"; echo "# Spec" > "$TMP/docs/specs/030-feat/spec.md"
g add -A; g commit -q -m "master spec dir"

make_input() {
  jq -n --arg cwd "$1" --arg cmd "$2" \
    '{"hook_event_name":"PreToolUse","session_id":"t1","cwd":$cwd,
      "tool_name":"Bash","tool_input":{"command":$cmd}}'
}
run() { CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" <<< "$(make_input "$1" "$2")" 2>/dev/null; }
decision() { echo "$1" | jq -r '.hookSpecificOutput.permissionDecision // empty'; }
deny_case() { assert_eq "$(decision "$(run "$TMP" "$1")")" "deny" "$2"; }
allow_case() { assert_empty "$(run "$TMP" "$1")" "$2"; }

# C1: evidence read from the source commit, not main's working tree
OUT=$(run "$TMP" "git merge 030-missing")
assert_json_field "$OUT" '.hookSpecificOutput.permissionDecision' "deny" "AC-9.2: deny when evidence.md missing on source"
assert_contains "$OUT" "030-feat" "AC-9.2: denial names the spec"
deny_case "git merge --no-ff 030-fail" "AC-9.3: deny when Status FAIL on source"
deny_case "git merge 030-lower" "RF-4: lowercase pass denied"
allow_case "git merge 030-pass" "AC-9.4: allow when source evidence PASS (master dir has no evidence)"
allow_case "git merge origin/030-pass" "RF-1: remote-prefixed source resolves to the source commit"
allow_case "git merge chore-release" "AC-9.5: unprefixed branch allowed"
deny_case "git merge 029-old" "every numbered feature is gated: 029 without evidence denied"
deny_case "git merge 001-first" "every numbered feature is gated: 001 without evidence denied"
allow_case "git merge 001-done" "every numbered feature is gated: 001 with PASS evidence allowed"
deny_case "git merge 0300-big" "RF-5: 4-digit 0300 without evidence denied"
allow_case "git merge 031-nodir" "numeric-prefixed branch whose spec dir is absent on source allowed"
allow_case "git merge no-such-branch" "unresolvable source allowed"
allow_case "git merge -- -030-pass" "source starting with - rejected (allowed, never gated)"

rm -f "$TMP/pwned"
run "$TMP" "git merge '030-pass;touch $TMP/pwned'" >/dev/null
[[ -e "$TMP/pwned" ]] && assert_eq executed literal "RF-1: metachar branch treated literally" || assert_eq ok ok "RF-1: metachar branch treated literally"

# C2: source-token parsing bypass forms
deny_case "git merge 030-missing -m 'Merge feature'" "C2: trailing -m message does not hide source"
deny_case "git merge 030-missing && git push" "C2: && chain does not hide source"
deny_case "git merge --no-ff 030-missing; git log" "C2: ; chain does not hide source"
deny_case "git merge 030-missing 2>&1" "C2: 2>&1 redirection does not hide source"
deny_case 'git merge --no-ff 030-missing -m "Merge feature"' "C2: finishing Option-1 form denied"
deny_case "git merge 030-missing || true" "C2: || chain does not hide source"
deny_case "git merge 030-missing | tee out" "C2: pipe does not hide source"
deny_case "git merge 030-missing>out" "C2: attached redirect does not hide source"
deny_case "git merge chore-release 030-missing" "C2: octopus: any gated head denies"
deny_case "git -C $TMP merge 030-missing" "C2: git -C <dir> merge is gated"
deny_case "git merge -m 'x y' -X ours 030-missing" "C2: values of -m/-X skipped, source found"
deny_case "git merge --message='a b' 030-missing" "C2: --opt=value forms are single tokens"
deny_case "git merge -s ours 030-missing" "C2: -s value skipped"
deny_case "git status && git merge 030-missing" "C2: merge after another command"
deny_case "git merge 030-pass && git merge 030-missing" "C2: second merge in chain also gated"
allow_case "git merge chore-release -m 'Merge 030-missing'" "C2: branch name inside -m message is not a head"
allow_case "git merge --no-ff 030-pass -m 'Merge feature' && git push" "C2: PASS source with message and chain allowed"
allow_case "git merge --abort" "empty source (git merge --abort) allowed"
allow_case "" "empty command allowed"

# tokenizer and option-parsing branches
deny_case 'git merge 030-\missing' "tokenizer: backslash-escaped char joins the word"
deny_case $'git status\ngit merge 030-missing' "tokenizer: newline ends a segment"
deny_case $'git merge\t030-missing' "tokenizer: tab separates words"
deny_case '(git merge 030-missing)' "tokenizer: subshell parentheses split segments"
deny_case '`git merge 030-missing`' "tokenizer: backtick substitution splits segments"
deny_case 'git merge "030-missing"' "tokenizer: double-quoted head unwrapped"
deny_case "git merge 030-missing 2>/dev/null" "tokenizer: 2>file redirect drops the fd digit"
deny_case "git -c core.editor=true merge 030-missing" "global -c <k=v> skipped"
deny_case "git --no-pager merge 030-missing" "global flag option skipped"
deny_case "git -C /nonexistent-dir-x -C $TMP merge 030-missing" "absolute -C path honored"
deny_case "git merge -- 030-missing" "-- makes the rest positional"
allow_case "git -C" "dangling -C allowed"
allow_case "git merge --no-ff" "merge with options only (no heads) allowed"
allow_case "git merge 'unterminated" "unterminated quote allowed (unresolvable head)"
allow_case "echo merge done" "mentions merge but is not git merge"
allow_case "git log merge" "git subcommand other than merge allowed"

# RF-2 (spec 032): a chained cd before git merge is still gated
deny_case "cd $TMP && git merge 030-missing" "chained cd && git merge still denied"
deny_case "cd /tmp; git merge --no-ff 030-fail" "chained cd; git merge still denied"
allow_case "cd $TMP && git merge 030-pass" "chained cd && git merge of an evidenced branch allowed"

# cwd absent -> $PWD
OUT=$(cd "$TMP" && jq -n '{"hook_event_name":"PreToolUse","session_id":"t1","tool_name":"Bash","tool_input":{"command":"git merge 030-missing"}}' \
  | CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" 2>/dev/null)
assert_eq "$(decision "$OUT")" "deny" "cwd absent falls back to PWD"

# rev-parse failure: SDD tree but not a git repo
mkdir -p "$TMP_NOGIT/docs/specs"
assert_empty "$(run "$TMP_NOGIT" "git merge 030-missing")" "non-git dir with docs/specs: allowed"

# HEAD = main is gated too
git -C "$TMP_MAIN" init -q -b main
mkdir -p "$TMP_MAIN/docs/specs/030-feat"; echo "# Spec" > "$TMP_MAIN/docs/specs/030-feat/spec.md"
git -C "$TMP_MAIN" add -A; git -C "$TMP_MAIN" -c user.email=t@t -c user.name=t commit -q -m init
git -C "$TMP_MAIN" branch 030-x
assert_eq "$(decision "$(run "$TMP_MAIN" "git merge 030-x")")" "deny" "HEAD = main is gated"

# AC-9.7 / RF-2: non-main HEAD allowed
g checkout -q -b 031-other
allow_case "git merge 030-missing" "AC-9.7: non-main HEAD allowed"
deny_case "git checkout master && git merge 030-missing" "checkout master in the same command is gated"
deny_case "git switch master; git merge 030-missing" "switch master in the same command is gated"
deny_case "git checkout -q master && git pull . 030-missing" "checkout master then pull is gated"
allow_case "git checkout master && git merge 030-pass" "checkout master then merge of an evidenced branch allowed"
g checkout -q master
allow_case "git checkout 031-other && git merge 030-missing" "switching off master first is not gated"
allow_case "git checkout -b scratch && git merge 030-missing" "new branch first is not gated"
deny_case "git checkout -- docs && git merge 030-missing" "path checkout does not change the branch"

# git pull <repo> <branch> merges too
deny_case "git pull . 030-missing" "pull . <branch> is gated"
deny_case "git pull --no-rebase . 030-fail" "pull with options is gated"
deny_case "git pull origin 030-missing" "pull <remote> <branch> falls back to the local branch"
allow_case "git pull . 030-pass" "pull of an evidenced branch allowed"
allow_case "git pull" "bare pull allowed"
allow_case "git pull origin master" "pull of master allowed"

# gh pr merge
deny_case "gh pr merge 030-missing --squash" "gh pr merge <branch> is gated"
deny_case "gh pr merge --body 'x y' owner:030-missing" "gh pr merge skips option values and owner prefix"
deny_case "gh pr merge 12 --squash" "gh pr merge <number> cannot be checked: denied"
deny_case "gh pr merge https://github.com/o/r/pull/12" "gh pr merge <url> cannot be checked: denied"
allow_case "gh pr merge 030-pass --merge" "gh pr merge of an evidenced branch allowed"
allow_case "gh pr merge chore-release" "gh pr merge of an unprefixed branch allowed"
allow_case "gh pr merge --disable-auto 12" "gh pr merge --disable-auto merges nothing"
allow_case "gh pr view 12" "other gh commands allowed"
g checkout -q 030-missing
deny_case "gh pr merge --squash" "gh pr merge with no selector uses the current branch"
g checkout -q master

# evidence is bound to the reviewed SHA
g checkout -q -b 040-stale 030-pass; echo x > "$TMP/code"; g add -A; g commit -q -m "after PASS"; g checkout -q master
g branch -q -f 030-stale 040-stale
deny_case "git merge 030-stale" "code committed after PASS is denied"

allow_case "git status" "AC-9.9: non-merge command allowed"
assert_empty "$(run "$TMP_NOSDD" "git merge 030-missing")" "AC-9.8: silent outside SDD project"

summarize

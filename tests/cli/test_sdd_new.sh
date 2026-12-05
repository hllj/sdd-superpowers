#!/usr/bin/env bash
# tests/cli/test_sdd_new.sh — `sdd new <slug>` (spec 032 T2). Atomic: any refusal creates nothing.
set -uo pipefail  # intentionally omits -e: assertions run commands that fail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"

echo "--- test_sdd_new.sh ---"

# repo_with_031: master repo with docs/specs/031-old/ committed.
repo_with_031() {
  new_repo
  mkdir -p "${REPO}/docs/specs/031-old"; echo "# Spec" > "${REPO}/docs/specs/031-old/spec.md"
  g add -A; g commit -q -m "031"
  SDD_CWD="${REPO}"
}
branch_now()  { g rev-parse --abbrev-ref HEAD; }
spec_dirs()   { find "${REPO}/docs/specs" -mindepth 1 -maxdepth 1 -type d -exec basename {} \; | sort | tr '\n' ' '; }
branch_list() { g for-each-ref --format='%(refname:short)' refs/heads refs/remotes | sort | tr '\n' ' '; }

# --- on master: directory, identity line, branch, printed path
repo_with_031
run_sdd new my-feature
assert_eq "${CODE}" "0" "on master creates dir, identity, branch and prints dir: exit 0"
assert_eq "${OUT}" "docs/specs/032-my-feature" "on master creates dir, identity, branch and prints dir: printed path"
assert_eq "$(cat "${REPO}/docs/specs/032-my-feature/progress.md" 2>/dev/null)" "# SDD progress — spec: docs/specs/032-my-feature/" \
  "on master creates dir, identity, branch and prints dir: progress.md holds only the identity line"
assert_eq "$(branch_now)" "032-my-feature" "on master creates dir, identity, branch and prints dir: branch created and switched"

# --- no commit made
assert_eq "$([[ -d "${REPO}/docs/specs/032-my-feature" ]] && g log --format=%s | head -n 1)" "031" "no commit made: spec dir created, HEAD commit unchanged"
assert_eq "$(g diff --cached --name-only)" "" "no commit made: nothing staged"
assert_eq "$(g rev-list --count HEAD)" "2" "no commit made: commit count unchanged"

# --- on another branch: stay, warn when the name does not match
repo_with_031
g checkout -q -b feature/x
run_sdd new my-feature
assert_eq "${CODE}" "0" "on other branch stays and warns on name mismatch: exit 0"
assert_eq "$(branch_now)" "feature/x" "on other branch stays and warns on name mismatch: stays"
assert_has "${ERR}" "032-my-feature" "on other branch stays and warns on name mismatch: warning names the expected branch"
assert_eq "$([[ -f "${REPO}/docs/specs/032-my-feature/progress.md" ]] && echo yes || echo no)" "yes" "on other branch: dir and log created"
repo_with_031
g checkout -q -b 032-my-feature
run_sdd new my-feature
assert_eq "${CODE}" "0" "on a correctly named branch: exit 0"
assert_eq "${ERR}" "" "on a correctly named branch: no warning"

for b in feat/032-my-feature feat/ABC-7-my-feature; do
  repo_with_031
  g checkout -q -b "$b"
  run_sdd new my-feature
  assert_eq "${CODE}" "0" "on $b: exit 0"
  assert_eq "${OUT}" "docs/specs/032-my-feature" "on $b: spec dir"
  assert_eq "${ERR}" "" "on $b: matches the convention, no warning"
done

# 033 AC-2.3: only three-digit branch numbers count
repo_with_031
mkdir -p "${REPO}/docs/specs/032-prev"
g branch fix/65-quote-hook-paths; g branch 2026-hotfix; g branch fix/650-x; g branch -D fix/650-x -q
run_sdd new my-feature
assert_eq "${OUT}" "docs/specs/033-my-feature" "033 AC-2.3: two- and four-digit branches are ignored"
# 033 AC-2.4
repo_with_031
g branch 040-other
run_sdd new my-feature
assert_eq "${OUT}" "docs/specs/041-my-feature" "033 AC-2.4: a three-digit branch without a spec dir counts"

# --- invalid slug: exit 2, nothing created
repo_with_031
BAD_SLUG=0
for slug in 'My-Feature' 'my feature' '-my-feature' 'my-feature-' 'a--b' '' 'my_feature' 'my/feature'; do
  run_sdd new "${slug}"
  [[ "${CODE}" -eq 2 && "$(spec_dirs)" == "031-old " && "$(branch_now)" == "master" && "$(branch_list)" == "master " ]] \
    || { BAD_SLUG=$((BAD_SLUG + 1)); echo "    slug '${slug}': exit ${CODE}, dirs $(spec_dirs), branch $(branch_now)"; }
done
assert_eq "${BAD_SLUG}" "0" "invalid slug exits 2, nothing created"
run_sdd new; assert_eq "${CODE}" "2" "usage error: no slug exits 2"
run_sdd new a b; assert_eq "${CODE}" "2" "usage error: two arguments exit 2"

# --- existing branch: exit 1, nothing created (RF3)
repo_with_031
g branch 032-my-feature
run_sdd new my-feature
assert_eq "${CODE}" "1" "existing branch → exit 1, nothing created: exit 1"
assert_has "${ERR}" "032-my-feature" "existing branch → exit 1, nothing created: names the existing branch"
assert_eq "$(spec_dirs)" "031-old " "existing branch → exit 1, nothing created: no dir"
assert_eq "$(branch_list)" "032-my-feature master " "existing branch → exit 1, nothing created: no new branch"
assert_eq "$(branch_now)" "master" "existing branch → exit 1, nothing created: still on master"

# --- number considers local and remote-tracking branches (RF3)
repo_with_031
g update-ref refs/remotes/origin/033-other HEAD
run_sdd new my-feature
assert_eq "${CODE}" "0" "number considers remote-tracking branches: exit 0"
assert_eq "${OUT}" "docs/specs/034-my-feature" "number considers remote-tracking branches"
repo_with_031
g branch 033-other
run_sdd new my-feature
assert_eq "${OUT}" "docs/specs/034-my-feature" "number considers local branches"
repo_with_031
g branch 009-small
run_sdd new my-feature
assert_eq "${OUT}" "docs/specs/032-my-feature" "number: a lower branch number does not lower the result"
repo_with_031
g branch 031.x-not-a-number; g branch release-2000
run_sdd new my-feature
assert_eq "${OUT}" "docs/specs/032-my-feature" "number: only a leading digit run counts"

# --- slug exists under another number: exit 1
repo_with_031
mkdir -p "${REPO}/docs/specs/029-my-feature"
run_sdd new my-feature
assert_eq "${CODE}" "1" "existing slug under another number → exit 1: exit 1"
assert_has "${ERR}" "029-my-feature" "existing slug under another number → exit 1: names the existing directory"
assert_eq "$(spec_dirs)" "029-my-feature 031-old " "existing slug under another number → exit 1: nothing created"
assert_eq "$(branch_now)" "master" "existing slug under another number → exit 1: branch unchanged"

# --- detached HEAD and no repo: exit 1, nothing created
repo_with_031
g checkout -q --detach
run_sdd new my-feature
assert_eq "${CODE}" "1" "detached HEAD → exit 1"
assert_eq "$(spec_dirs)" "031-old " "detached HEAD → nothing created"
new_tmp; mkdir -p "${TMP}/docs/specs/031-old"
SDD_CWD="${TMP}" run_sdd new my-feature
assert_eq "${CODE}" "1" "outside git repo → exit 1"
assert_eq "$(find "${TMP}/docs/specs" -mindepth 1 -maxdepth 1 -type d -exec basename {} \; | tr '\n' ' ')" "031-old " "outside git repo → nothing created"

# --- branch creation failing leaves nothing created (a pre-commit-style hook cannot stop `git switch -c`; a
# read-only refs dir does)
repo_with_031
chmod a-w "${REPO}/.git/refs/heads"
run_sdd new my-feature
chmod u+w "${REPO}/.git/refs/heads"
assert_eq "$([[ "${CODE}" -eq 1 ]] || [[ "$(id -u)" -eq 0 ]] && echo ok || echo "exit ${CODE}")" "ok" "git switch -c failure → exit 1"
if [[ "$(id -u)" -ne 0 ]]; then
  assert_eq "$(spec_dirs)" "031-old " "git switch -c failure → no spec directory created"
  assert_has "${ERR}" "could not create branch" "git switch -c failure → names the failure"
fi

summarize

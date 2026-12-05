#!/usr/bin/env bash
# tests/cli/helpers.sh — setup and assertion utilities for the sdd CLI tests. Source this file.
# Adds to ../hooks/helpers.sh: run_sdd, fixture builders and a few assertions. No production logic.
CLI_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${CLI_DIR}/../hooks/helpers.sh"

ROOT="$(cd "${CLI_DIR}/../.." && pwd)"
SDD="${ROOT}/bin/sdd"          # tests call the CLI by repo path, never bare `sdd`
FIX="${CLI_DIR}/fixtures"      # CLI fixtures
HOOK_FIX="${ROOT}/tests/hooks/fixtures"
IDENTITY_099='# SDD progress — spec: docs/specs/099-sample/'

# Temp dirs are removed on exit. new_tmp / new_repo set globals (a $(...) call would lose the registration).
CLI_TMPS=()
trap 'rm -rf "${CLI_TMPS[@]+"${CLI_TMPS[@]}"}"' EXIT

# new_tmp: sets TMP to a fresh empty temp dir.
new_tmp() { TMP=$(mktemp -d); CLI_TMPS+=("${TMP}"); }

# g <git args…>: git in $REPO with a fixed identity.
g() { git -C "${REPO}" -c user.email=t@t -c user.name=t "$@"; }

# new_repo [branch]: sets REPO to a git repo with one empty commit on <branch> (default master) and docs/specs/.
new_repo() {
  new_tmp; REPO="${TMP}"
  git -C "${REPO}" init -q -b "${1:-master}"
  g commit -q --allow-empty -m init
  mkdir -p "${REPO}/docs/specs"
}

# run_sdd <args…>: runs bin/sdd in ${SDD_CWD:-$PWD}. Sets OUT (stdout), ERR (stderr), CODE (exit status).
run_sdd() {
  local errf
  errf=$(mktemp)
  OUT=$(cd "${SDD_CWD:-${PWD}}" && "${SDD}" "$@" 2>"${errf}"); CODE=$?
  ERR=$(<"${errf}"); rm -f "${errf}"
}

# add_spec <dir-name> [progress lines…]: creates ${REPO}/docs/specs/<dir-name>/ with spec.md and progress.md
# (identity line first). Sets SPEC to the absolute dir.
add_spec() {
  local name="$1"; shift
  SPEC="${REPO}/docs/specs/${name}"
  mkdir -p "${SPEC}"
  printf '# Spec\n\n**Status:** Approved\n' > "${SPEC}/spec.md"
  { printf '# SDD progress — spec: docs/specs/%s/\n' "${name}"; (( $# == 0 )) || printf '%s\n' "$@"; } > "${SPEC}/progress.md"
}

# assert_has <haystack> <fixed-needle> <label>: like assert_contains but the needle is a literal string.
assert_has() {
  if printf '%s\n' "$1" | grep -qF -- "$2"; then PASS=$((PASS + 1)); echo "  PASS: $3"
  else FAIL=$((FAIL + 1)); echo "  FAIL: $3 — '$2' not found in: $1"; fi
}

# assert_lacks <haystack> <fixed-needle> <label>
assert_lacks() {
  if printf '%s\n' "$1" | grep -qF -- "$2"; then FAIL=$((FAIL + 1)); echo "  FAIL: $3 — '$2' unexpectedly found in: $1"
  else PASS=$((PASS + 1)); echo "  PASS: $3"; fi
}

# assert_same_file <file-a> <file-b> <label>: byte-identical.
assert_same_file() {
  if cmp -s "$1" "$2"; then PASS=$((PASS + 1)); echo "  PASS: $3"
  else FAIL=$((FAIL + 1)); echo "  FAIL: $3 — files differ"; fi
}

#!/usr/bin/env bash
# End-to-end live dogfood for feature 032. Each call runs ONE user turn of a headless
# Claude Code session in a throwaway project, with this checkout as the plugin, and
# prints the session id and the agent's reply. The person driving the run answers
# each approval stop with the next call.
#
#   e2e.sh setup <work-dir>                      create projects e1 (new feature) and e2 (planned feature)
#   e2e.sh turn <project-dir> <log-dir> <name> <session-id|new> <prompt>
set -uo pipefail  # no -e: a failed turn is reported, not fatal

PLUGIN="$(cd "$(dirname "$0")/../../../.." && pwd)"

new_repo() {
  mkdir -p "$1/docs/specs" "$1/.claude/memory/steering"
  git -C "$1" init -q -b master
  git -C "$1" config user.email dogfood@example.invalid
  git -C "$1" config user.name dogfood
  printf '# todo-cli\n\nA tiny Bash todo tool. Follow the SDD workflow for features. Tests: `bash tests/run.sh`.\n' > "$1/CLAUDE.md"
  printf '# Memory Index\n' > "$1/.claude/memory/MEMORY.md"
  printf -- '---\nscope: test-strategy\nloaded-by: sdd-plan, sdd-execute, sdd-review\n---\n# Test Strategy\n\n- test-command: `bash tests/run.sh`\n- `coverage-command`: none\n- `coverage-format`: unsupported\n- `branch-threshold`: 90\n' > "$1/.claude/memory/steering/test-strategy.md"
  mkdir -p "$1/tests"
  printf '#!/usr/bin/env bash\n# Runs every tests/test_*.sh; exits non-zero if any fails.\nrc=0\nfor t in "$(dirname "$0")"/test_*.sh; do [ -e "$t" ] || continue; bash "$t" || rc=1; done\nexit $rc\n' > "$1/tests/run.sh"
  printf '#!/usr/bin/env bash\n# export: print todos as text\ncat "$(dirname "$0")/todos.txt"\n' > "$1/export.sh"
  printf 'buy milk\nwrite docs\n' > "$1/todos.txt"
  # Older finished features, so new ones are numbered >= 030 and the merge evidence gate applies.
  mkdir -p "$1/docs/specs/034-seed"
  printf '%s\n' '# SDD progress — spec: docs/specs/034-seed/' 'Phase: finish — complete — 2026-12-01' > "$1/docs/specs/034-seed/progress.md"
  git -C "$1" add -A && git -C "$1" commit -q -m init
}

setup() {
  local w="$1"
  mkdir -p "${w}"
  new_repo "${w}/e1"
  new_repo "${w}/e2"
  local d="docs/specs/035-json-export"
  ( cd "${w}/e2" && git switch -q -c 035-json-export && mkdir -p "${d}" \
    && printf '%s\n' '# Feature 035: JSON export' '' '**Type:** architectural' '**Status:** Approved' '**Version:** 1.0.0' '**Branch:** `035-json-export`' '' '## Problem Statement' '' 'export.sh only prints plain text; scripts need JSON.' '' '## User Stories' '' '### Story 1: JSON output' '' '- [ ] **AC-1.1** Given todos.txt has lines When `export.sh --json` runs Then it prints a JSON array of the lines' '- [ ] **AC-1.2** Given todos.txt is empty When `export.sh --json` runs Then it prints `[]`' '- [ ] **AC-1.3** Given no flag When `export.sh` runs Then output is unchanged' > "${d}/spec.md" \
    && printf '%s\n' '# Plan: JSON export' '' '**Spec:** docs/specs/035-json-export/spec.md' '' '## Global Constraints' '' '- Bash only, no jq.' '- Suite: `bash tests/run.sh` exits 0.' '' '## Review Focus' '' '1. Escaping of quotes and backslashes. Pinned by T1 "quotes escaped".' '' '## Wave 0: Contracts and Stubs' '' '### Task T1: JSON encoder and --json flag' '' '**Files:** export.sh, tests/test_export.sh' '**Interfaces:** `export.sh [--json]`' '**Test cases:**' '- "json prints array": Given two todos When --json Then `["buy milk","write docs"]`' '- "empty prints []": Given empty file When --json Then `[]`' '- "quotes escaped": Given a todo with a double quote When --json Then it is escaped' '- "text unchanged": Given no flag Then plain lines' '' '**Implements:** Story 1 | **Satisfies:** AC-1.1, AC-1.2, AC-1.3' '**Depends on:** nothing' '**Wave:** 0' > "${d}/plan.md" \
    && printf '%s\n' "# SDD progress — spec: ${d}/" 'Phase: specify — complete — 2026-12-05' 'Phase: plan — started — 2026-12-05' 'Phase: plan — complete — 2026-12-05' 'Handoff: plan — done: plan.md saved — next: start Wave 0 with T1 — open: none' > "${d}/progress.md" \
    && git add -A && git commit -q -m "docs(035): spec and plan" )
  echo "projects: ${w}/e1 ${w}/e2"
}

turn() {
  local proj="$1" logs="$2" name="$3" sid="$4" prompt="$5"
  local -a resume=()
  [[ "${sid}" == new ]] || resume=(--resume "${sid}")
  mkdir -p "${logs}"
  ( cd "${proj}" && timeout 1500 claude -p "${prompt}" "${resume[@]}" \
      --plugin-dir "${PLUGIN}" \
      --model sonnet \
      --output-format stream-json --verbose \
      --permission-mode acceptEdits \
      --allowedTools "Bash(sdd *)" "Bash(git *)" "Bash(bash *)" "Bash(chmod *)" "Bash(./*)" \
                     "Bash(ls *)" "Bash(cat *)" "Bash(mkdir *)" "Bash(grep *)" "Bash(wc *)" \
                     "Read" "Write" "Edit" "Glob" "Grep" "Skill" "Agent" "TodoWrite" ) \
      > "${logs}/${name}.jsonl" 2> "${logs}/${name}.err"
  echo "exit=$?"
  jq -r 'select(.type=="result") | "session=\(.session_id) turns=\(.num_turns) cost=\(.total_cost_usd)"' "${logs}/${name}.jsonl"
  jq -r 'select(.type=="assistant") | .message.content[] | select(.type=="tool_use") | "TOOL " + .name + ": " + ((.input.skill // .input.subagent_type // .input.command // .input.file_path // "")|tostring|gsub("\n";" ⏎ ")|.[0:140])' "${logs}/${name}.jsonl"
  jq -r 'select(.type=="user") | .message.content[]? | select(.type=="tool_result" and .is_error==true) | "DENIED/ERR: " + ((.content|if type=="array" then map(.text? // "")|join(" ") else tostring end)|.[0:160])' "${logs}/${name}.jsonl"
  echo "--- reply"
  jq -r 'select(.type=="result") | .result' "${logs}/${name}.jsonl"
}

case "${1:-}" in
  setup) setup "${2:?work-dir}" ;;
  turn)  shift; turn "$@" ;;
  *) echo "usage: e2e.sh setup <work-dir> | turn <project> <logs> <name> <session|new> <prompt>" >&2; exit 2 ;;
esac

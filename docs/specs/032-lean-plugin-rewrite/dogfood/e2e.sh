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
                     "Read" "Write" "Edit" "Glob" "Grep" "Skill" "Agent" "TodoWrite" \
                     "Edit(.claude/**)" "Write(.claude/**)" ) \
      > "${logs}/${name}.jsonl" 2> "${logs}/${name}.err"
  echo "exit=$?"
  jq -r 'select(.type=="result") | "session=\(.session_id) turns=\(.num_turns) cost=\(.total_cost_usd)"' "${logs}/${name}.jsonl"
  jq -r 'select(.type=="assistant") | .message.content[] | select(.type=="tool_use") | "TOOL " + .name + ": " + ((.input.skill // .input.subagent_type // .input.command // .input.file_path // "")|tostring|gsub("\n";" ⏎ ")|.[0:140])' "${logs}/${name}.jsonl"
  jq -r 'select(.type=="user") | .message.content[]? | select(.type=="tool_result" and .is_error==true) | "DENIED/ERR: " + ((.content|if type=="array" then map(.text? // "")|join(" ") else tostring end)|.[0:160])' "${logs}/${name}.jsonl"
  echo "--- reply"
  jq -r 'select(.type=="result") | .result' "${logs}/${name}.jsonl"
}

setup_coverage() { # projects for the skills the e1/e2 runs did not reach
  local w="$1"
  mkdir -p "${w}/c1-init"
  git -C "${w}/c1-init" init -q -b main
  printf '#!/usr/bin/env bash\n# todo: add and list todos\n' > "${w}/c1-init/todo.sh"
  git -C "${w}/c1-init" config user.email dogfood@example.invalid
  git -C "${w}/c1-init" config user.name dogfood
  git -C "${w}/c1-init" add -A && git -C "${w}/c1-init" commit -q -m init
  new_repo "${w}/c2-arch"
  new_repo "${w}/c3-debug"
  printf '#!/usr/bin/env bash\n# count: print how many todos there are\nwc -l < "$(dirname "$0")/todos.txt" | tr -d " " | sed "s/$/ todo/"\n' > "${w}/c3-debug/count.sh"
  printf '#!/usr/bin/env bash\n# Tests for count.sh\nd="$(dirname "$0")/.."\nout=$(bash "$d/count.sh")\n[ "$out" = "2 todos" ] && echo "ok - plural count" || { echo "not ok - plural count: got $out"; exit 1; }\n' > "${w}/c3-debug/tests/test_count.sh"
  git -C "${w}/c3-debug" add -A && git -C "${w}/c3-debug" commit -q -m "count.sh with test"
  new_repo "${w}/c4-integrations"
  mkdir -p "${w}/c4-integrations/.claude/skills/jira-ticket"
  printf -- '---\nname: jira-ticket\ndescription: Use when a spec or story needs a Jira ticket filed or updated\n---\n\n# Jira Ticket\n\nFile a Jira story from a spec.\n' > "${w}/c4-integrations/.claude/skills/jira-ticket/SKILL.md"
  printf '| Trigger Skill | Custom Skill | Purpose |\n|---|---|---|\n' > "${w}/c4-integrations/.claude/integrations.md"
  git -C "${w}/c4-integrations" add -A && git -C "${w}/c4-integrations" commit -q -m "jira skill"
  echo "coverage projects in ${w}: c1-init c2-arch c3-debug c4-integrations (c5 reuses e1)"
}

setup_parallel() { # c6: planned feature whose Wave 1 has two disjoint tasks, for Parallel mode and implementer agents
  local w="$1" d="docs/specs/036-word-tools"
  new_repo "${w}/c6-parallel"
  ( cd "${w}/c6-parallel" && git switch -q -c 036-word-tools && mkdir -p "${d}" \
    && printf '%s\n' '# Feature 036: word tools' '' '**Type:** architectural' '**Status:** Approved' '**Version:** 1.0.0' '**Branch:** `036-word-tools`' '' '## Problem Statement' '' 'Users want quick stats on todos.' '' '## User Stories' '' '### Story 1: Word count' '' '- [ ] **AC-1.1** Given todos.txt When `words.sh` runs Then it prints the total word count' '' '### Story 2: Longest todo' '' '- [ ] **AC-2.1** Given todos.txt When `longest.sh` runs Then it prints the longest line' '- [ ] **AC-2.2** Given an empty todos.txt When `longest.sh` runs Then it prints nothing and exits 0' > "${d}/spec.md" \
    && printf '%s\n' '# Plan: word tools' '' '**Spec:** docs/specs/036-word-tools/spec.md' '' '## Global Constraints' '' '- Bash only. Each script reads todos.txt next to itself.' '- Suite: `bash tests/run.sh` exits 0.' '' '## Review Focus' '' '1. Empty file handling. Pinned by T2 "empty prints nothing".' '' '## Wave 0: Contracts and Stubs' '' 'None needed: the two scripts share no interface.' '' '## Wave 1: Tools' '' '### Task T1: words.sh' '' '**Files:** words.sh, tests/test_words.sh' '**Interfaces:** `words.sh` prints an integer' '**Test cases:**' '- "counts words": Given "buy milk" and "write docs" Then `4`' '' '**Implements:** Story 1 | **Satisfies:** AC-1.1' '**Depends on:** nothing' '**Wave:** 1' '' '### Task T2: longest.sh' '' '**Files:** longest.sh, tests/test_longest.sh' '**Interfaces:** `longest.sh` prints one line' '**Test cases:**' '- "prints longest": Given "buy milk" and "write docs" Then `write docs`' '- "empty prints nothing": Given an empty file Then no output, exit 0' '' '**Implements:** Story 2 | **Satisfies:** AC-2.1, AC-2.2' '**Depends on:** nothing' '**Wave:** 1' > "${d}/plan.md" \
    && printf '%s\n' "# SDD progress — spec: ${d}/" 'Phase: specify — complete — 2026-12-05' 'Phase: plan — started — 2026-12-05' 'Phase: plan — complete — 2026-12-05' 'Ruling: execution mode Parallel — Wave 1 has two tasks with disjoint files — slower than Native for a tiny feature' 'Handoff: plan — done: plan.md saved — next: run Wave 1 (T1, T2) in Parallel — open: none' > "${d}/progress.md" \
    && git add -A && git commit -q -m "docs(036): spec and plan" )
  echo "parallel project: ${w}/c6-parallel"
}

case "${1:-}" in
  setup) setup "${2:?work-dir}" ;;
  setup-coverage) setup_coverage "${2:?work-dir}" ;;
  setup-parallel) setup_parallel "${2:?work-dir}" ;;
  turn)  shift; turn "$@" ;;
  *) echo "usage: e2e.sh setup <work-dir> | turn <project> <logs> <name> <session|new> <prompt>" >&2; exit 2 ;;
esac

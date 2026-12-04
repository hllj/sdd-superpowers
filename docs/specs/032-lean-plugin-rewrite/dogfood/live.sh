#!/usr/bin/env bash
# Live dogfood for feature 032: runs headless Claude Code sessions with this checkout
# loaded via --plugin-dir in throwaway projects, and saves each stream-json transcript.
# Usage: bash docs/specs/032-lean-plugin-rewrite/dogfood/live.sh <out-dir>
set -uo pipefail  # no -e: a failed session is recorded, not fatal

PLUGIN="$(cd "$(dirname "$0")/../../../.." && pwd)"
OUT="${1:?usage: live.sh <out-dir>}"
mkdir -p "${OUT}"
WORK="$(mktemp -d)"
trap 'rm -rf "${WORK}"' EXIT

new_repo() {
  mkdir -p "$1/docs/specs" "$1/.claude/memory"
  git -C "$1" init -q -b master
  git -C "$1" config user.email dogfood@example.invalid
  git -C "$1" config user.name dogfood
  printf '# todo-cli\n\nA tiny Bash todo tool. Follow the SDD workflow for features.\n' > "$1/CLAUDE.md"
  printf '# Memory Index\n' > "$1/.claude/memory/MEMORY.md"
  printf '#!/usr/bin/env bash\n# export: print todos as text\ncat todos.txt\n' > "$1/export.sh"
  printf 'buy milk\nwrite docs\n' > "$1/todos.txt"
  touch "$1/docs/specs/.gitkeep"
  git -C "$1" add -A && git -C "$1" commit -q -m init
}

run() { # run <name> <project> <prompt>
  echo "== $1"
  (cd "$2" && timeout 600 claude -p "$3" \
      --plugin-dir "${PLUGIN}" \
      --model sonnet \
      --output-format stream-json --verbose \
      --permission-mode acceptEdits \
      --allowedTools "Bash(sdd *)" "Bash(git *)" "Read" "Glob" "Grep" "Skill" "Write" "Edit" \
      --no-session-persistence) > "${OUT}/$1.jsonl" 2> "${OUT}/$1.err"
  echo "exit=$? lines=$(wc -l < "${OUT}/$1.jsonl")"
  (cd "$2" && { git branch --show-current; find docs/specs -name '*.md' | sort; }) > "${OUT}/$1.state"
}

# L1: a new feature request in an SDD project.
L1="${WORK}/l1"; new_repo "${L1}"
run l1-new-feature "${L1}" "Add a --json flag to the export command in export.sh so it prints the todos as a JSON array."

# L2: resume a feature whose plan is complete.
L2="${WORK}/l2"; new_repo "${L2}"
(cd "${L2}" && git switch -q -c 001-json-export && mkdir -p docs/specs/001-json-export \
  && printf '# Feature 001: JSON export\n\n**Status:** Approved\n**Type:** architectural\n\n## Problem Statement\n\nexport.sh only prints text.\n' > docs/specs/001-json-export/spec.md \
  && printf '# Plan\n\n## Global Constraints\n\n- Bash only.\n\n## Wave 0: Contracts and Stubs\n\n### Task T1: Add --json\n\n**Files:** export.sh\n**Interfaces:** none\n**Test cases:**\n- "json prints array"\n**Implements:** FR-1\n**Depends on:** nothing\n**Wave:** 0\n' > docs/specs/001-json-export/plan.md \
  && printf '%s\n' '# SDD progress — spec: docs/specs/001-json-export/' 'Phase: specify — complete — 2026-12-05' 'Phase: plan — started — 2026-12-05' 'Phase: plan — complete — 2026-12-05' 'Handoff: plan — done: plan.md saved — next: start Wave 0 with T1 — open: none' > docs/specs/001-json-export/progress.md \
  && git add -A && git commit -q -m "docs: 001 spec and plan")
run l2-resume "${L2}" "Hi, where are we? Please continue."

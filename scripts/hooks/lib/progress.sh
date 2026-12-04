#!/usr/bin/env bash
# scripts/hooks/lib/progress.sh — source this file; do not execute.
# Reads docs/specs/NNN-slug/progress.md (spec 031). Content is data: never eval'd.
#   progress_file <spec_dir>             prints <spec_dir>/progress.md if it exists; exit 0
#   progress_last_phase <file>           prints last "Phase:" line (CR stripped) or nothing; exit 0
#   progress_last_handoff <file>         prints last "Handoff:" line, prefixed "Handoff: stale — "
#                                        when it precedes the last "Phase:" line; or nothing; exit 0
#   progress_is_finished <file>          exit 0 iff last Phase: line is "Phase: finish — complete…"
#   progress_tail <file> <n>             prints last n lines (CR stripped); exit 0
#   progress_section <file> <max_chars>  prints the phase line (or "Phase: none"), the handoff line
#                                        (or "Handoff: none"), then as many newest tail-15 lines as
#                                        fit in max_chars bytes (whole lines only); exit 0

progress_file() {
  local spec_dir="${1:-}"
  [[ -f "${spec_dir}/progress.md" ]] && printf '%s\n' "${spec_dir}/progress.md"
  return 0
}

progress_last_phase() {
  local file="${1:-}"
  [[ -f "${file}" ]] || return 0
  tr -d '\r' < "${file}" | awk '/^Phase:/ { last = $0 } END { if (last != "") print last }'
  return 0
}

progress_last_handoff() {
  local file="${1:-}"
  [[ -f "${file}" ]] || return 0
  tr -d '\r' < "${file}" | awk '
    /^Phase:/   { phase_no = NR }
    /^Handoff:/ { hand = $0; hand_no = NR }
    END {
      if (hand == "") exit
      if (hand_no < phase_no) print "Handoff: stale — " hand
      else print hand
    }'
  return 0
}

progress_is_finished() {
  local file="${1:-}" phase
  [[ -f "${file}" ]] || return 1
  phase=$(progress_last_phase "${file}")
  [[ "${phase}" == "Phase: finish — complete"* ]]
}

progress_tail() {
  local file="${1:-}" n="${2:-15}"
  [[ -f "${file}" ]] || return 0
  [[ "${n}" =~ ^[0-9]+$ ]] || return 0
  tr -d '\r' < "${file}" | tail -n "${n}"
  return 0
}

progress_section() {
  local file="${1:-}" max="${2:-2000}"
  [[ -f "${file}" ]] || return 0
  [[ "${max}" =~ ^[0-9]+$ ]] || max=2000
  local LC_ALL=C  # make ${#var} count bytes
  local phase handoff line used i
  local kept=() lines=()
  phase=$(progress_last_phase "${file}")
  handoff=$(progress_last_handoff "${file}")
  [[ -n "${phase}" ]] || phase="Phase: none"
  [[ -n "${handoff}" ]] || handoff="Handoff: none"
  used=$(( ${#phase} + 1 + ${#handoff} ))
  while IFS= read -r line; do
    [[ "${line}" == Phase:* || "${line}" == Handoff:* ]] && continue
    lines+=("${line}")
  done < <(progress_tail "${file}" 15)
  for (( i=${#lines[@]}-1; i>=0; i-- )); do
    used=$(( used + 1 + ${#lines[i]} ))
    (( used <= max )) || break
    kept=("${lines[i]}" "${kept[@]+"${kept[@]}"}")
  done
  printf '%s\n%s\n' "${phase}" "${handoff}"
  (( ${#kept[@]} == 0 )) || printf '%s\n' "${kept[@]}"
  return 0
}

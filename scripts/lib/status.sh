# scripts/lib/status.sh — source only.
#   status_next <spec_dir>   prints the Resume Table skill, "none" (finished), or "unknown" (no progress.md, identity
#                            only, or unrecognised phase); reads **Type:** in spec.md for the specify-complete row
#   status_print <cwd>       prints the 4-line Status Format (spec 032); always exit 0

status_next() {
  local spec_dir="${1:-}" file phase body name state rest type
  file=$(progress_file "${spec_dir}")
  [[ -n "${file}" ]] || { echo unknown; return 0; }
  phase=$(progress_last_phase "${file}")
  [[ -n "${phase}" ]] || { echo unknown; return 0; }
  if progress_is_finished "${file}"; then echo none; return 0; fi
  body="${phase#Phase: }"
  name="${body%% — *}"
  rest="${body#"${name}"}"
  rest="${rest# — }"
  state="${rest%% — *}"
  case "${state}" in
    started)
      case "${name}" in
        brainstorm) echo sdd-brainstorm ;;
        specify)    echo sdd-specify ;;
        plan)       echo sdd-plan ;;
        execute)    echo sdd-execute ;;
        review)     echo sdd-review ;;
        finish)     echo finishing-a-development-branch ;;
        *)          echo unknown ;;
      esac ;;
    complete)
      case "${name}" in
        brainstorm) echo sdd-specify ;;
        specify)
          type=""
          if [[ -f "${spec_dir}/spec.md" ]]; then
            type=$(tr -d '\r' < "${spec_dir}/spec.md" | sed -n 's/^\*\*Type:\*\*[[:space:]]*//p' | head -n 1)
          fi
          if [[ "${type}" == bounded* ]]; then echo "sdd-execute (Native)"; else echo sdd-plan; fi ;;
        plan)       echo sdd-execute ;;
        execute)    echo sdd-review ;;
        review)
          case "${rest}" in
            *"evidence PASS"*) echo finishing-a-development-branch ;;
            *"evidence FAIL"*) echo sdd-execute ;;
            *)                 echo unknown ;;
          esac ;;
        *)          echo unknown ;;
      esac ;;
    *) echo unknown ;;
  esac
  return 0
}

status_print() {
  local cwd="${1:-${PWD}}" spec_dir file phase handoff next rel
  spec_dir=$(active_spec_strict "${cwd}")
  if [[ -z "${spec_dir}" ]]; then
    printf 'Spec: none\nPhase: none\nHandoff: none\nNext: none\n'
    return 0
  fi
  rel="docs/specs/${spec_dir##*/}"
  file=$(progress_file "${spec_dir}")
  phase=""; handoff=""
  if [[ -n "${file}" ]]; then
    phase=$(progress_last_phase "${file}")
    handoff=$(progress_last_handoff "${file}")
  fi
  [[ -n "${phase}" ]] || phase="Phase: none"
  if [[ -z "${handoff}" ]]; then
    handoff="Handoff: none"
  else
    handoff="${handoff/Handoff: stale — Handoff: /Handoff: stale — }"
  fi
  next=$(status_next "${spec_dir}")
  printf 'Spec: %s\n%s\n%s\nNext: %s\n' "${rel}" "${phase}" "${handoff}" "${next}"
  return 0
}

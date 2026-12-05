# scripts/lib/progress-grammar.sh — source only. Spec 031 grammar.
#   progress_check_line [--template] <line>  exit 0 valid; exit 1 + reason on stdout.
#                                            --template: each <…> token matches any field or enum value.
#   progress_add <spec_dir> <line>           validate, then append; creates progress.md with the identity line if
#                                            absent; duplicate "<p> — started" → stderr "skipped: duplicate started",
#                                            exit 0; invalid → stderr reason, exit 1, file untouched; missing dir → exit 1
#   progress_lint <file>                     line 1 must be the identity line; blank lines allowed; prints
#                                            "<file>:<n>: <reason>" per bad line; exit 0 clean, 1 otherwise

# _pg_split <string>: sets PG_FIELDS to the string split on " — " (space, em dash, space).
_pg_split() {
  local rest="${1}"
  PG_FIELDS=()
  while [[ "${rest}" == *" — "* ]]; do
    PG_FIELDS+=("${rest%%" — "*}")
    rest="${rest#*" — "}"
  done
  PG_FIELDS+=("${rest}")
}

# _pg_atom <regex>: wraps a token regex; in template mode a whole <…> token also matches.
_pg_atom() {
  if [[ "${PG_TEMPLATE}" == "1" ]]; then
    printf '(%s|<[^<>]*>)' "${1}"
  else
    printf '(%s)' "${1}"
  fi
}

# _pg_free <text>: free-text value — non-empty, and in exact mode not a bare <…> placeholder.
_pg_free() {
  local text="${1}"
  [[ -n "${text}" ]] || return 1
  [[ "${text}" =~ ^[[:space:]]+$ ]] && return 1
  if [[ "${PG_TEMPLATE}" != "1" && "${text}" =~ ^\<[^\<\>]*\>$ ]]; then
    return 1
  fi
  return 0
}

# _pg_labelled <label> <text>: text must be "<label> <free text>".
_pg_labelled() {
  local label="${1}" text="${2}"
  [[ "${text}" == "${label} "* ]] || return 1
  _pg_free "${text#"${label} "}"
}

progress_check_line() {
  local PG_TEMPLATE=0
  if [[ "${1:-}" == "--template" ]]; then
    PG_TEMPLATE=1
    shift
  fi
  local line="${1-}"
  local PG_FIELDS=()
  local body n re phase_re date_re id_re sha_re num_re ver_re bump_re decision

  if [[ -z "${line}" ]]; then
    echo "empty line"
    return 1
  fi
  if [[ "${line}" == *$'\n'* || "${line}" == *$'\r'* ]]; then
    echo "line contains a line break"
    return 1
  fi

  phase_re=$(_pg_atom 'brainstorm|specify|plan|execute|review|finish')
  date_re=$(_pg_atom '[0-9]{4}-[0-9]{2}-[0-9]{2}')
  id_re=$(_pg_atom '[A-Za-z0-9.-]+')
  sha_re=$(_pg_atom '[0-9a-fA-F]{4,40}')
  num_re=$(_pg_atom '[0-9]+')
  ver_re=$(_pg_atom '[0-9]+\.[0-9]+\.[0-9]+')
  bump_re=$(_pg_atom 'PATCH|MINOR|MAJOR')

  case "${line}" in
    "Phase: "*)
      body="${line#"Phase: "}"
      _pg_split "${body}"
      n=${#PG_FIELDS[@]}
      if (( n != 3 && n != 4 )); then
        echo "Phase: expected '<phase> — <started|complete> — <date>[ — evidence <PASS|FAIL>]'"; return 1
      fi
      [[ "${PG_FIELDS[0]}" =~ ^${phase_re}$ ]] || { echo "Phase: unknown phase '${PG_FIELDS[0]}'"; return 1; }
      re="^$(_pg_atom 'started|complete')\$"
      [[ "${PG_FIELDS[1]}" =~ ${re} ]] || { echo "Phase: state must be started or complete"; return 1; }
      [[ "${PG_FIELDS[2]}" =~ ^${date_re}$ ]] || { echo "Phase: date must be YYYY-MM-DD"; return 1; }
      if (( n == 4 )); then
        re="^evidence $(_pg_atom 'PASS|FAIL')\$"
        [[ "${PG_FIELDS[3]}" =~ ${re} ]] || { echo "Phase: trailing field must be 'evidence PASS' or 'evidence FAIL'"; return 1; }
      fi
      ;;
    "Task "*)
      re="^Task ${id_re}: (.*)\$"
      [[ "${line}" =~ ${re} ]] || { echo "Task: expected 'Task <task-id>: complete — commits <sha>..<sha> — tests: <result>'"; return 1; }
      body="${BASH_REMATCH[2]}"
      _pg_split "${body}"
      (( ${#PG_FIELDS[@]} == 3 )) || { echo "Task: expected 3 fields"; return 1; }
      [[ "${PG_FIELDS[0]}" == "complete" ]] || { echo "Task: first field must be 'complete'"; return 1; }
      re="^commits ${sha_re}\\.\\.${sha_re}\$"
      [[ "${PG_FIELDS[1]}" =~ ${re} ]] || { echo "Task: commits field must be 'commits <sha>..<sha>'"; return 1; }
      _pg_labelled "tests:" "${PG_FIELDS[2]}" || { echo "Task: third field must be 'tests: <result>'"; return 1; }
      ;;
    "Wave "*)
      re="^Wave ${num_re}: (.*)\$"
      [[ "${line}" =~ ${re} ]] || { echo "Wave: expected 'Wave <n>: <check|complete> — <detail>'"; return 1; }
      body="${BASH_REMATCH[2]}"
      _pg_split "${body}"
      (( ${#PG_FIELDS[@]} == 2 )) || { echo "Wave: expected 2 fields"; return 1; }
      re="^$(_pg_atom 'check|complete')\$"
      [[ "${PG_FIELDS[0]}" =~ ${re} ]] || { echo "Wave: first field must be check or complete"; return 1; }
      _pg_free "${PG_FIELDS[1]}" || { echo "Wave: detail is empty"; return 1; }
      ;;
    "Ruling: "*)
      body="${line#"Ruling: "}"
      _pg_split "${body}"
      (( ${#PG_FIELDS[@]} == 3 )) || { echo "Ruling: expected '<decision> — <why> — <cost if wrong>'"; return 1; }
      decision="${PG_FIELDS[0]}"
      if [[ "${decision}" == "spec "* ]]; then
        re="^spec ${bump_re} v${ver_re}: (.+)\$"
        [[ "${decision}" =~ ${re} ]] || { echo "Ruling: spec decision must be 'spec <PATCH|MINOR|MAJOR> v<X.Y.Z>: <change>'"; return 1; }
        _pg_free "${BASH_REMATCH[3]}" || { echo "Ruling: spec change is empty"; return 1; }
      else
        _pg_free "${decision}" || { echo "Ruling: decision is empty"; return 1; }
      fi
      _pg_free "${PG_FIELDS[1]}" || { echo "Ruling: why is empty"; return 1; }
      _pg_free "${PG_FIELDS[2]}" || { echo "Ruling: cost if wrong is empty"; return 1; }
      ;;
    "BLOCKED: "*)
      body="${line#"BLOCKED: "}"
      _pg_split "${body}"
      (( ${#PG_FIELDS[@]} == 3 )) || { echo "BLOCKED: expected '<task-id> — <cause> — <action taken>'"; return 1; }
      [[ "${PG_FIELDS[0]}" =~ ^${id_re}$ ]] || { echo "BLOCKED: bad task id '${PG_FIELDS[0]}'"; return 1; }
      _pg_free "${PG_FIELDS[1]}" || { echo "BLOCKED: cause is empty"; return 1; }
      _pg_free "${PG_FIELDS[2]}" || { echo "BLOCKED: action taken is empty"; return 1; }
      ;;
    "Fix: "*)
      body="${line#"Fix: "}"
      _pg_split "${body}"
      (( ${#PG_FIELDS[@]} == 3 )) || { echo "Fix: expected '<finding-id> — <what> — <test result>'"; return 1; }
      [[ "${PG_FIELDS[0]}" =~ ^${id_re}$ ]] || { echo "Fix: bad finding id '${PG_FIELDS[0]}'"; return 1; }
      _pg_free "${PG_FIELDS[1]}" || { echo "Fix: what is empty"; return 1; }
      _pg_free "${PG_FIELDS[2]}" || { echo "Fix: test result is empty"; return 1; }
      ;;
    "Finding: "*)
      body="${line#"Finding: "}"
      _pg_split "${body}"
      (( ${#PG_FIELDS[@]} == 2 )) || { echo "Finding: expected '<summary> — <deferred|noted>'"; return 1; }
      _pg_free "${PG_FIELDS[0]}" || { echo "Finding: summary is empty"; return 1; }
      re="^$(_pg_atom 'deferred|noted')\$"
      [[ "${PG_FIELDS[1]}" =~ ${re} ]] || { echo "Finding: last field must be deferred or noted"; return 1; }
      ;;
    "Handoff: "*)
      body="${line#"Handoff: "}"
      _pg_split "${body}"
      (( ${#PG_FIELDS[@]} == 4 )) || { echo "Handoff: expected '<phase|none> — done: <…> — next: <…> — open: <…|none>'"; return 1; }
      re="^$(_pg_atom 'brainstorm|specify|plan|execute|review|finish|none')\$"
      [[ "${PG_FIELDS[0]}" =~ ${re} ]] || { echo "Handoff: unknown phase '${PG_FIELDS[0]}'"; return 1; }
      _pg_labelled "done:" "${PG_FIELDS[1]}" || { echo "Handoff: second field must be 'done: <text>'"; return 1; }
      _pg_labelled "next:" "${PG_FIELDS[2]}" || { echo "Handoff: third field must be 'next: <text>'"; return 1; }
      _pg_labelled "open:" "${PG_FIELDS[3]}" || { echo "Handoff: fourth field must be 'open: <text|none>'"; return 1; }
      ;;
    *)
      echo "unknown prefix; expected one of Phase:, Task <id>:, Wave <n>:, Ruling:, BLOCKED:, Fix:, Finding:, Handoff:"
      return 1
      ;;
  esac
  return 0
}

progress_add() {
  local spec_dir="${1:-}" line="${2-}"
  local file reason last identity phase_prefix
  if [[ -z "${spec_dir}" || ! -d "${spec_dir}" ]]; then
    echo "progress add: spec dir not found: ${spec_dir}" >&2
    return 1
  fi
  if ! reason=$(progress_check_line "${line}"); then
    echo "progress add: ${reason}" >&2
    return 1
  fi
  file="${spec_dir}/progress.md"
  if [[ "${line}" =~ ^(Phase:\ [a-z]+)\ —\ started\ — ]]; then
    phase_prefix="${BASH_REMATCH[1]}"
    last=$(progress_last_phase "${file}")
    if [[ "${last}" == "${phase_prefix} — started — "* ]]; then
      echo "skipped: duplicate started" >&2
      return 0
    fi
  fi
  if [[ ! -f "${file}" ]]; then
    identity="# SDD progress — spec: docs/specs/$(basename "${spec_dir%/}")/"
    printf '%s\n' "${identity}" > "${file}" || return 1
  elif [[ -s "${file}" && -n "$(tail -c 1 "${file}")" ]]; then
    printf '\n' >> "${file}" || return 1
  fi
  printf '%s\n' "${line}" >> "${file}"
}

progress_lint() {
  local file="${1:-}" raw line n=0 bad=0 reason
  if [[ ! -f "${file}" ]]; then
    echo "${file}:1: file not found"
    return 1
  fi
  while IFS= read -r raw || [[ -n "${raw}" ]]; do
    n=$(( n + 1 ))
    line="${raw%$'\r'}"
    if (( n == 1 )); then
      if [[ ! "${line}" =~ ^"# SDD progress — spec: docs/specs/"[^/]+/$ ]]; then
        echo "${file}:1: line 1 must be the identity line '# SDD progress — spec: docs/specs/<NNN-slug>/'"
        bad=1
      fi
      continue
    fi
    [[ -z "${line}" ]] && continue
    if ! reason=$(progress_check_line "${line}"); then
      echo "${file}:${n}: ${reason}"
      bad=1
    fi
  done < "${file}"
  if (( n == 0 )); then
    echo "${file}:1: line 1 must be the identity line '# SDD progress — spec: docs/specs/<NNN-slug>/'"
    return 1
  fi
  return "${bad}"
}

# scripts/lib/shell-words.sh — source only.
#   shell_words <cmd>   fills global array SHELL_WORDS with the words of <cmd>, with SHELL_WORDS_SEP ($'\x01')
#                       between command segments; same tokenisation as pre-bash-merge-evidence-gate.sh today
#                       Quotes group words; unquoted ; | & > < ( ) ` and newlines end a segment. Nothing is evaluated.
#                       SHELL_WORDS always ends with a SHELL_WORDS_SEP so callers can flush the last segment.
# shellcheck disable=SC2034  # SHELL_WORDS_SEP and SHELL_WORDS are consumed by sourcing scripts
SHELL_WORDS_SEP=$'\x01'
shell_words() {
  local cmd="$1" cur="" has=0 q="" c i
  local digit_re='^[0-9]+$'
  SHELL_WORDS=()
  _shell_words_flush() {
    if (( has )); then SHELL_WORDS+=("${cur}"); fi
    cur=""; has=0
  }
  for (( i = 0; i < ${#cmd}; i++ )); do
    c="${cmd:i:1}"
    if [[ -n "${q}" ]]; then
      if [[ "${c}" == "${q}" ]]; then q=""; else cur+="${c}"; fi
      continue
    fi
    case "${c}" in
      "'"|'"') q="${c}"; has=1 ;;
      '\')     i=$(( i + 1 )); cur+="${cmd:i:1}"; has=1 ;;
      ' '|$'\t') _shell_words_flush ;;
      ';'|'|'|'&'|'<'|'>'|'('|')'|'`'|$'\n')
        # a bare fd number before a redirection (2>&1) is not a word
        if [[ ( "${c}" == ">" || "${c}" == "<" ) && "${cur}" =~ ${digit_re} ]]; then
          cur=""; has=0
        fi
        _shell_words_flush
        if (( ${#SHELL_WORDS[@]} > 0 )) && [[ "${SHELL_WORDS[${#SHELL_WORDS[@]}-1]}" != "${SHELL_WORDS_SEP}" ]]; then
          SHELL_WORDS+=("${SHELL_WORDS_SEP}")
        fi ;;
      *) cur+="${c}"; has=1 ;;
    esac
  done
  _shell_words_flush
  SHELL_WORDS+=("${SHELL_WORDS_SEP}")
}

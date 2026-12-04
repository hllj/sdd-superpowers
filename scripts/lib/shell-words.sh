# scripts/lib/shell-words.sh — source only.
#   shell_words <cmd>   fills global array SHELL_WORDS with the words of <cmd>, with SHELL_WORDS_SEP ($'\x01')
#                       between command segments; same tokenisation as pre-bash-merge-evidence-gate.sh today
# shellcheck disable=SC2034  # SHELL_WORDS_SEP and SHELL_WORDS are consumed by sourcing scripts
SHELL_WORDS_SEP=$'\x01'
shell_words() { SHELL_WORDS=(); return 1; }

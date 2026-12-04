# scripts/lib/steering.sh — source only.
#   steering_print <cwd> <skill>   for each .claude/memory/steering/*.md whose loaded-by lists <skill>: prints
#                                  "=== <path> ===" then the content; always exit 0
steering_print() {
  local cwd="${1:-.}" skill="${2:-}" f line item
  for f in "${cwd}"/.claude/memory/steering/*.md; do
    [[ -f "${f}" ]] || continue
    # loaded-by value from the frontmatter block only
    line=$(awk 'NR==1&&$0!="---"{exit} NR>1&&$0=="---"{exit} /^loaded-by:/{sub(/^loaded-by:[[:space:]]*/,""); print; exit}' "${f}") || line=""
    line="${line//[\[\]\"\']/}"
    while IFS= read -r item; do
      item="${item#"${item%%[![:space:]]*}"}"
      item="${item%"${item##*[![:space:]]}"}"
      if [[ -n "${item}" && "${item}" == "${skill}" ]]; then
        echo "=== ${f} ==="
        cat "${f}" || true
        break
      fi
    done < <(printf '%s\n' "${line}" | tr ',' '\n')
  done
  return 0
}

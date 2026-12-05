# scripts/lib/lint.sh — source only.
#   lint_skills [dir]    checks every <dir>/*/SKILL.md and references/*.md (spec FR-1 rules, link and skill-name
#                        resolution); prints "<file>: <rule>"; exit 0/1
#   lint_plan <file>     task fields, no fences outside "## Wave 0", Review Focus ≤5; prints "<file>: <rule>"; exit 0/1
#   lint_memory <file>   the same issue strings post-write-memory-validate.sh emits today, one per line; exit 0/1
#                        (the MEMORY.md index is looked up under ${SDD_CWD:-$PWD}/.claude/memory/)
#   body_words <file>    prints the wc -w count of the file with its YAML frontmatter removed

# _lint_frontmatter <file>: the lines between the opening and closing --- (nothing without frontmatter).
_lint_frontmatter() {
  awk 'NR==1 { if ($0 !~ /^---/) exit; next } /^---/ { exit } { print }' "$1"
}

# _lint_body <file>: the file with its YAML frontmatter removed.
_lint_body() {
  awk 'NR==1 && /^---/ { fm=1; next } fm && /^---/ { fm=0; next } !fm { print }' "$1"
}

# _lint_unfenced <file>: the body with fenced code blocks removed.
_lint_unfenced() {
  _lint_body "$1" | awk '/^[[:space:]]*```/ { f=!f; next } !f { print }'
}

body_words() {
  [[ -f "${1:-}" ]] || { echo "body_words: no such file: ${1:-}" >&2; return 1; }
  _lint_body "$1" | wc -w | tr -d ' '
}

# _lint_refs <skills_dir> <rel_file>: link and skill-name resolution for one file.
_lint_refs() {
  local root="$1" rel="$2" file link target name
  file="${root}/${rel}"
  while IFS= read -r link; do
    target="${link%%#*}"
    case "${target}" in
      ""|http://*|https://*|mailto:*) continue ;;
    esac
    [[ -e "$(dirname "${file}")/${target}" ]] || echo "${rel}: broken link (missing file): ${link}"
  done < <(_lint_unfenced "${file}" | grep -o '\]([^)[:space:]]*)' | sed 's/^](//; s/)$//' || true)
  while IFS= read -r name; do
    [[ -f "${root}/${name}/SKILL.md" ]] || echo "${rel}: unknown skill reference: sdd-superpowers:${name}"
  done < <(_lint_unfenced "${file}" | grep -o 'sdd-superpowers:[a-z0-9][a-z0-9-]*' | sed 's/^sdd-superpowers://; s/-*$//' | sort -u || true)
}

lint_skills() {
  local dir="${1:-}" skill name rel limit words fm desc h1 ref out="" line section
  [[ -d "${dir}" ]] || { echo "lint skills: no such directory: ${dir}" >&2; return 1; }
  for skill in "${dir}"/*/SKILL.md; do
    [[ -f "${skill}" ]] || continue
    name="$(basename "$(dirname "${skill}")")"
    rel="${name}/SKILL.md"
    fm="$(_lint_frontmatter "${skill}")"
    if ! grep -q '^name:[[:space:]]*[^[:space:]]' <<< "${fm}"; then
      out+="${rel}: frontmatter is missing name"$'\n'
    fi
    desc="$(grep -m1 '^description:' <<< "${fm}" | sed 's/^description:[[:space:]]*//; s/^["'\'']//; s/["'\'']$//' || true)"
    if [[ "${desc}" != "Use when"* ]]; then
      out+="${rel}: description must start with \"Use when\""$'\n'
    elif [[ ${#desc} -ge 1024 ]]; then
      out+="${rel}: description must be under 1024 chars (${#desc})"$'\n'
    fi
    h1="$(_lint_unfenced "${skill}" | grep -c '^# ' || true)"
    [[ "${h1}" == "1" ]] || out+="${rel}: expected exactly one H1, found ${h1}"$'\n'
    for section in Steps Gates; do
      _lint_unfenced "${skill}" | grep -q "^## ${section}[[:space:]]*$" || out+="${rel}: missing \"## ${section}\" section"$'\n'
    done
    limit=250
    case "${name}" in
      test-driven-development|systematic-debugging|verification-before-completion) limit=300 ;;
    esac
    words="$(body_words "${skill}")"
    [[ "${words}" -le "${limit}" ]] || out+="${rel}: body is ${words} words, over the ${limit}-word limit"$'\n'
    line="$(_lint_refs "${dir}" "${rel}")"
    [[ -z "${line}" ]] || out+="${line}"$'\n'
    for ref in "$(dirname "${skill}")"/references/*.md; do
      [[ -f "${ref}" ]] || continue
      rel="${name}/references/$(basename "${ref}")"
      words="$(body_words "${ref}")"
      [[ "${words}" -le 800 ]] || out+="${rel}: ${words} words, over the 800-word limit"$'\n'
      line="$(_lint_refs "${dir}" "${rel}")"
      [[ -z "${line}" ]] || out+="${line}"$'\n'
    done
  done
  [[ -z "${out}" ]] && return 0
  printf '%s' "${out}"
  return 1
}

lint_plan() {
  local file="${1:-}" out="" task fields f count
  [[ -f "${file}" ]] || { echo "lint plan: no such file: ${file}" >&2; return 1; }
  # Fenced code is allowed only inside the "## Wave 0" section.
  count="$(awk '/^## /{ w0 = ($0 ~ /^## Wave 0/) } /^```/ && !w0 { n++ } END { print n+0 }' "${file}")"
  if [[ "${count}" -ne 0 ]]; then
    # A misplaced fence breaks the task structure, so report it alone.
    printf '%s\n' "${file}: fenced code outside \"## Wave 0\" (${count} fence lines)"
    return 1
  fi
  # Every task carries the six fields, matched inside the task's own section.
  while IFS= read -r task; do
    fields="$(awk -v t="${task}" '
      /^### Task / { cur = ($0 ~ "^### Task " t ":"); next }
      /^## /       { cur = 0 }
      cur          { print }' "${file}")"
    for f in Files Interfaces "Test cases" Implements "Depends on" Wave; do
      grep -q "^\*\*${f}:\*\*" <<< "${fields}" || out+="${file}: task ${task} is missing the \"${f}\" field"$'\n'
    done
  done < <(sed -n 's/^### Task \([^:]*\):.*/\1/p' "${file}")
  count="$(awk '/^## /{ r = ($0 ~ /^## Review Focus/); next } r && /^[0-9]+\./ { n++ } END { print n+0 }' "${file}")"
  [[ "${count}" -le 5 ]] || out+="${file}: Review Focus has ${count} entries, over the limit of 5"$'\n'
  [[ -z "${out}" ]] && return 0
  printf '%s' "${out}"
  return 1
}

lint_memory() {
  local file="${1:-}" cwd="${SDD_CWD:-${PWD}}" out="" fm fname slug
  [[ -f "${file}" ]] || { echo "lint memory: no such file: ${file}" >&2; return 1; }
  if ! grep -q '^---' "${file}"; then
    out+="Missing YAML frontmatter. Add --- delimiters and required fields: name, description, metadata.type"$'\n'
  else
    fm="$(awk 'BEGIN{p=0} /^---/{p++; if(p==2)exit; next} p==1{print}' "${file}")"
    fname="$(basename "${file}")"
    grep -q '^name:' <<< "${fm}" || out+=".claude/memory/${fname} is missing the 'name' field in frontmatter"$'\n'
    grep -q '^description:' <<< "${fm}" || out+=".claude/memory/${fname} is missing the 'description' field in frontmatter"$'\n'
    grep -q 'type:' <<< "${fm}" || out+=".claude/memory/${fname} is missing the 'metadata.type' field in frontmatter (under metadata:)"$'\n'
    slug="$(grep '^name:' <<< "${fm}" | sed "s/^name:[[:space:]]*//" | tr -d '"'"'" || true)"
    if [[ -n "${slug}" ]]; then
      if [[ ! -f "${cwd}/.claude/memory/MEMORY.md" ]]; then
        out+=".claude/memory/MEMORY.md does not exist. Create it and add: '- [Title](${fname}) — description'"$'\n'
      # Indexed when MEMORY.md links the file as "(<fname>)" (its convention) or names the slug (v5 behaviour).
      elif ! grep -qF -e "(${fname})" -e "${slug}" "${cwd}/.claude/memory/MEMORY.md"; then
        out+="Name slug '${slug}' not found in .claude/memory/MEMORY.md. Add: '- [Title](${fname}) — one-line description'"$'\n'
      fi
    fi
  fi
  [[ -z "${out}" ]] && return 0
  printf '%s' "${out}"
  return 1
}

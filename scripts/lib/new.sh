# scripts/lib/new.sh — source only.
#   spec_next_number <cwd>   prints the 3-digit max(NNN over docs/specs/*, local and remote-tracking branch names) + 1
#   spec_new <cwd> <slug>    order: slug check (exit 2) → number → slug exists under any number (exit 1) → on
#                            main/master create+switch branch NNN-slug (exit 1 if it exists or fails) → mkdir +
#                            identity line → print dir. Detached HEAD or no repo → exit 1. Never commits.

spec_next_number() {
  local cwd="${1:-${PWD}}" max=0 name n ref
  for name in "${cwd}/docs/specs/"*/; do
    [[ -d "${name}" ]] || continue
    name="${name%/}"; name="${name##*/}"
    [[ "${name}" =~ ^([0-9]+)- ]] || continue
    n=$((10#${BASH_REMATCH[1]}))
    if (( n > max )); then max="${n}"; fi
  done
  while IFS= read -r ref; do
    name="${ref##*/}"
    # Only the padded form counts: fix/65-… and 2026-hotfix are not spec numbers.
    [[ "${name}" =~ ^([0-9]{3})- ]] || continue
    n=$((10#${BASH_REMATCH[1]}))
    if (( n > max )); then max="${n}"; fi
  done < <(git -C "${cwd}" for-each-ref --format='%(refname:short)' refs/heads refs/remotes 2>/dev/null || true)
  printf '%03d\n' $((max + 1))
}

spec_new() {
  local cwd="${1:-${PWD}}" slug="${2:-}"
  local slug_re='^[a-z0-9]+(-[a-z0-9]+)*$'
  local branch num name target ref

  if [[ ! "${slug}" =~ ${slug_re} ]]; then
    echo "sdd new: invalid slug '${slug}' (use lowercase letters, digits and single hyphens)" >&2
    return 2
  fi
  git -C "${cwd}" rev-parse --git-dir >/dev/null 2>&1 || { echo "sdd new: not inside a git repository" >&2; return 1; }
  branch=$(git -C "${cwd}" symbolic-ref -q --short HEAD 2>/dev/null || true)
  [[ -n "${branch}" ]] || { echo "sdd new: detached HEAD; check out a branch first" >&2; return 1; }

  num=$(spec_next_number "${cwd}")

  for name in "${cwd}/docs/specs/"*"-${slug}"/; do
    [[ -d "${name}" ]] || continue
    name="${name%/}"; name="${name##*/}"
    if [[ "${name}" =~ ^[0-9]+-${slug}$ ]]; then
      echo "sdd new: spec directory already exists: docs/specs/${name}" >&2
      return 1
    fi
  done
  # Already on a branch named <digits>-<slug>: adopt its number; that branch is not a conflict.
  if [[ "${branch##*/}" =~ ^([0-9]+)-${slug}$ ]]; then
    num=$(printf '%03d' $((10#${BASH_REMATCH[1]})))
  fi
  while IFS= read -r ref; do
    [[ "${ref}" == "${branch}" ]] && continue
    name="${ref##*/}"
    if [[ "${name}" =~ ^[0-9]+-${slug}$ ]]; then
      echo "sdd new: branch already exists: ${ref}" >&2
      return 1
    fi
  done < <(git -C "${cwd}" for-each-ref --format='%(refname:short)' refs/heads refs/remotes 2>/dev/null || true)

  target="${num}-${slug}"
  if [[ "${branch}" == "main" || "${branch}" == "master" ]]; then
    git -C "${cwd}" switch -q -c "${target}" 2>/dev/null || { echo "sdd new: could not create branch ${target}" >&2; return 1; }
  elif [[ "${branch##*/}" != "${target}" ]] && ! [[ "${branch}" == */* && "${branch##*/}" =~ ^[A-Z]+-[0-9]+-${slug}$ ]]; then
    echo "sdd new: warning: current branch '${branch}' is not named ${target}" >&2
  fi

  mkdir -p "${cwd}/docs/specs/${target}"
  printf '# SDD progress — spec: docs/specs/%s/\n' "${target}" > "${cwd}/docs/specs/${target}/progress.md"
  echo "docs/specs/${target}"
  return 0
}

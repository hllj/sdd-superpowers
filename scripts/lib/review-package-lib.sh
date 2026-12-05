# scripts/lib/review-package-lib.sh — source only.
#   review_package <spec_dir|-> <base> <head> [coverage_file]   run from inside the target git repo; prints the
#                                                             path of the written package. Exit 2 on usage or
#                                                             range errors. Runs in a subshell so its exit
#                                                             codes and EXIT trap stay local.
review_package() (
  BOUNDED_NOTE="bounded: no plan.md — acceptance criteria in spec govern"

  usage() {
    echo "usage: sdd review-package <spec-dir|-> <base> <head> [coverage-file]" >&2
    exit 2
  }

  [[ $# -ge 3 && $# -le 4 ]] || usage

  spec_dir="${1%/}"
  base_ref="$2"
  head_ref="$3"
  coverage_file="${4:-}"

  base=$(git rev-parse --verify "${base_ref}^{commit}" 2>/dev/null) || {
    echo "review-package: cannot resolve base '${base_ref}'" >&2
    exit 2
  }
  head=$(git rev-parse --verify "${head_ref}^{commit}" 2>/dev/null) || {
    echo "review-package: cannot resolve head '${head_ref}'" >&2
    exit 2
  }

  if [[ "${base}" == "${head}" ]]; then
    echo "review-package: empty range ${base}..${head} (base equals head)" >&2
    exit 2
  fi
  if ! git merge-base --is-ancestor "${base}" "${head}"; then
    echo "review-package: base is not an ancestor of head (range ${base}..${head})" >&2
    exit 2
  fi

  git_dir=$(git rev-parse --absolute-git-dir)
  out="${git_dir}/sdd-review-package-${head:0:7}.md"

  TMP=$(mktemp)
  trap 'rm -rf "${TMP}"' EXIT

  # "-" means there is no spec: nothing is read from a spec directory.
  no_spec=0
  if [[ "${spec_dir}" == "-" ]]; then no_spec=1; spec_dir="/dev/null/no-spec"; fi
  plan="${spec_dir}/plan.md"

  # Exclude the progress log from the diff: its Ruling lines are already in ## Rulings.
  excludes=()
  top=$(git rev-parse --show-toplevel)
  # git resolves the repo-relative path itself: BSD realpath (macOS) lacks -m.
  if spec_top=$(git -C "${spec_dir}" rev-parse --show-toplevel 2>/dev/null) && [[ "${spec_top}" == "${top}" ]]; then
    prefix=$(git -C "${spec_dir}" rev-parse --show-prefix)
    excludes=(-- ":(top)" ":(top,exclude)${prefix}progress.md")
  fi
  {
    echo "# Review Package"
    echo
    echo "## Range"
    echo
    echo "- base: ${base}"
    echo "- head: ${head}"
    echo
    echo '```text'
    git diff --stat "${base}" "${head}" ${excludes[@]+"${excludes[@]}"}
    echo '```'
    echo
    echo "## Spec"
    echo
    if [[ -f "${spec_dir}/spec.md" ]]; then cat "${spec_dir}/spec.md"; else echo "not provided"; fi
    echo
    echo "## Plan"
    echo
    if [[ -f "${plan}" ]]; then cat "${plan}"; elif (( no_spec )); then echo "not provided"; else echo "${BOUNDED_NOTE}"; fi
    echo
    echo "## Review Focus"
    echo
    if [[ -f "${plan}" ]]; then
      awk '/^## Review Focus[[:space:]]*$/ {f=1; next} f && /^## / {exit} f' "${plan}"
    elif (( no_spec )); then
      echo "not provided"
    else
      echo "${BOUNDED_NOTE}"
    fi
    echo
    echo "## Rulings"
    echo
    if [[ -f "${spec_dir}/progress.md" ]]; then
      grep -F 'Ruling:' "${spec_dir}/progress.md" || true
    fi
    echo
    echo "## Coverage"
    echo
    if [[ -n "${coverage_file}" && -f "${coverage_file}" ]]; then
      cat "${coverage_file}"
    else
      echo "not provided"
    fi
    echo
    echo "## Diff"
    echo
    echo '```diff'
    git diff "${base}" "${head}" ${excludes[@]+"${excludes[@]}"}
    echo '```'
  } > "${TMP}"

  mv "${TMP}" "${out}"
  echo "${out}"
)

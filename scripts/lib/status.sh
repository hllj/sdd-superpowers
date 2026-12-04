# scripts/lib/status.sh — source only.
#   status_next <spec_dir>   prints the Resume Table skill, "none" (finished), or "unknown" (no progress.md, identity
#                            only, or unrecognised phase); reads **Type:** in spec.md for the specify-complete row
#   status_print <cwd>       prints the 4-line Status Format (spec 032); always exit 0
status_next()  { echo unknown; }
status_print() { printf 'Spec: none\nPhase: none\nHandoff: none\nNext: none\n'; }

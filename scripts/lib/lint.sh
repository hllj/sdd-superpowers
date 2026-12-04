# scripts/lib/lint.sh — source only.
#   lint_skills [dir]    checks every <dir>/*/SKILL.md and references/*.md (spec FR-1 rules, link and skill-name
#                        resolution); prints "<file>: <rule>"; exit 0/1
#   lint_plan <file>     task fields, no fences outside "## Wave 0", Review Focus ≤5; prints "<file>: <rule>"; exit 0/1
#   lint_memory <file>   the same issue strings post-write-memory-validate.sh emits today; exit 0/1
#   body_words <file>    prints the wc -w count of the file with its YAML frontmatter removed
lint_skills() { return 1; }
lint_plan()   { return 1; }
lint_memory() { return 1; }
body_words()  { return 1; }

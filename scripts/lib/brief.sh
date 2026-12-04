# scripts/lib/brief.sh — source only.
#   main_root <cwd>                prints the absolute parent of `git rev-parse --path-format=absolute --git-common-dir`
#   brief_write <plan> <task_id>   writes <main_root>/.sdd/<NNN-slug>/briefs/<id>.md (Global Constraints + the
#                                  "### Task <id>:" section up to the next ### or ## heading), creates reports/,
#                                  deletes reports/<id>.md, prints "brief: <path>" and "report: <path>"; exit 1 if
#                                  the plan or task is missing (nothing written)
main_root()   { return 1; }
brief_write() { return 1; }

# scripts/lib/new.sh — source only.
#   spec_next_number <cwd>   prints the 3-digit max(NNN over docs/specs/*, local and remote-tracking branch names) + 1
#   spec_new <cwd> <slug>    order: slug check (exit 2) → number → slug exists under any number (exit 1) → on
#                            main/master create+switch branch NNN-slug (exit 1 if it exists or fails) → mkdir +
#                            identity line → print dir. Detached HEAD or no repo → exit 1. Never commits.
spec_next_number() { return 1; }
spec_new()         { return 1; }

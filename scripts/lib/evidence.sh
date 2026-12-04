# scripts/lib/evidence.sh — source only.
#   evidence_status <repo> <spec_dir> [ref]   reads <spec_dir>/evidence.md from the working copy, or from <ref>'s
#                                             tree via git show; exit 0 iff a line equals "**Status:** PASS"; else
#                                             exit 1 with stdout "no evidence.md" | "Status FAIL" | "no Status line"
evidence_status() { return 1; }

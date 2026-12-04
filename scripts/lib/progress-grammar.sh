# scripts/lib/progress-grammar.sh — source only. Spec 031 grammar.
#   progress_check_line [--template] <line>  exit 0 valid; exit 1 + reason on stdout.
#                                            --template: each <…> token matches any field or enum value.
#   progress_add <spec_dir> <line>           validate, then append; creates progress.md with the identity line if
#                                            absent; duplicate "<p> — started" → stderr "skipped: duplicate started",
#                                            exit 0; invalid → stderr reason, exit 1, file untouched; missing dir → exit 1
#   progress_lint <file>                     line 1 must be the identity line; blank lines allowed; prints
#                                            "<file>:<n>: <reason>" per bad line; exit 0 clean, 1 otherwise
progress_check_line() { return 1; }
progress_add()        { return 1; }
progress_lint()       { return 1; }

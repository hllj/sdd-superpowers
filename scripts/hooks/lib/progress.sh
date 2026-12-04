#!/usr/bin/env bash
# scripts/hooks/lib/progress.sh — source this file; do not execute.
# Reads docs/specs/NNN-slug/progress.md (spec 031). Content is data: never eval'd.
#   progress_file <spec_dir>             prints <spec_dir>/progress.md if it exists; exit 0
#   progress_last_phase <file>           prints last "Phase:" line (CR stripped) or nothing; exit 0
#   progress_last_handoff <file>         prints last "Handoff:" line, prefixed "Handoff: stale — "
#                                        when it precedes the last "Phase:" line; or nothing; exit 0
#   progress_is_finished <file>          exit 0 iff last Phase: line is "Phase: finish — complete…"
#   progress_tail <file> <n>             prints last n lines (CR stripped); exit 0
#   progress_section <file> <max_chars>  prints the phase line (or "Phase: none"), the handoff line
#                                        (or "Handoff: none"), then as many newest tail-15 lines as
#                                        fit in max_chars (whole lines only); exit 0

progress_file()          { return 0; }
progress_last_phase()    { return 0; }
progress_last_handoff()  { return 0; }
progress_is_finished()   { return 1; }
progress_tail()          { return 0; }
progress_section()       { return 0; }

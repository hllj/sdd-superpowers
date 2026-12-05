# scripts/lib/reminder.sh — source only.
#   reminder_marker <session_id>   prints the path whose existence means the Stop reminder is not needed
reminder_marker() {
  printf '%s/sdd-stop-reminded-%s\n' "${TMPDIR:-/tmp}" "$1"
}

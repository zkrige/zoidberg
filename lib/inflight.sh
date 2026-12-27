#!/bin/bash
# BSD stat has no -c, GNU stat's -f means something else entirely.
file_mtime() { stat -c %Y "$1" 2>/dev/null || stat -f %m "$1" 2>/dev/null; }

marker_label() {
  local base
  case "$1" in
    "$IN_PROGRESS_FILE") echo "Telegram turn" ;;
    *)
      base="$(basename "$1")"
      base="${base#.}"
      echo "cron task '${base%.inflight}'"
      ;;
  esac
}

# live_markers - one label per dispatch currently open, empty when idle.
# lib/telegram-run.sh writes telegram-in-progress.json before posting to the bot
# channel and removes it when the turn finalizes; cron.sh's _cron_post does the
# same with state/.<task>.inflight, one per concurrently dispatched task. An
# unmatched glob stays literal and drops out on the missing-mtime check.
live_markers() {
  local path mtime age label
  local paths=("$IN_PROGRESS_FILE" "${STATE_PATH}"/.*.inflight)
  for path in "${paths[@]}"; do
    # Also covers the file vanishing between two polls: no mtime, no dispatch.
    mtime="$(file_mtime "$path")" || continue
    age=$(( $(date +%s) - mtime ))
    label="$(marker_label "$path")"
    if [ "$age" -ge "$STALE_AFTER" ]; then
      # stdout here is the caller's label list, so the log goes to stderr.
      say "ignoring stale marker for ${label}: ${age}s old, past the ${STALE_AFTER}s dispatch limit" >&2
      continue
    fi
    echo "$label"
  done
}

# Command substitution drops the trailing newline, so no dangling separator.
one_line() { printf '%s' "$1" | tr '\n' ',' | sed 's/,/, /g'; }


#!/bin/bash
# Runs in the background after a prompt. Waits (if a delay is set), then switches to LeetCode
# only if Claude is still on the same turn and you haven't moved on yourself.
DIR="$(cd "$(dirname "$0")" && pwd)"
. "$DIR/lib.sh"

RUN="$1" TOKEN="$2" TRANSCRIPT="$3" SIZE="${4:-0}"
still_busy() { [ "$(cat "$RUN/busy" 2>/dev/null)" = "$TOKEN" ]; }

sleep "$(lb_delay)"

# Claude already finished, needs you, or a newer prompt took over.
still_busy || exit 0

# You pressed Esc (no Stop hook fires for that).
if [ -f "$TRANSCRIPT" ] && tail -c +"$((SIZE + 1))" "$TRANSCRIPT" 2>/dev/null | grep -q 'Request interrupted by user'; then
  rm -f "$RUN/busy"
  exit 0
fi

# You switched to some other app yourself; don't yank you away from it.
[ "$(lb_front_app)" = "$(cat "$RUN/return-app" 2>/dev/null)" ] || exit 0

# Mark first, then re-check, so a Stop hook that runs in between always
# sees "switched" and sends you back.
touch "$RUN/switched"
if ! still_busy; then
  rm -f "$RUN/switched"
  exit 0
fi
lb_show_leetcode "$(cat "$RUN/browser" 2>/dev/null)"

#!/bin/bash
# UserPromptSubmit: remember which app you're in, then hand off to switch-later.sh,
# which waits a few seconds and switches to LeetCode only if Claude is still working.
# Must stay fast and print nothing: stdout from this hook is added to Claude's context.
DIR="$(cd "$(dirname "$0")" && pwd)"
. "$DIR/lib.sh"

INPUT="$(cat)"
lb_enabled || exit 0
RUN="$(lb_session_dir "$INPUT")"
[ -n "$RUN" ] || exit 0

FRONT="$(lb_front_app)"
BROWSER="$(lb_browser_id)"
# Nothing to do if we can't tell where you are, or you're already in the browser.
[ -n "$FRONT" ] && [ -n "$BROWSER" ] && [ "$FRONT" != "$BROWSER" ] || exit 0

mkdir -p "$RUN"
printf '%s\n' "$FRONT" > "$RUN/return-app"
printf '%s\n' "$BROWSER" > "$RUN/browser"
rm -f "$RUN/switched"
TOKEN="$$.$RANDOM"
printf '%s\n' "$TOKEN" > "$RUN/busy"

# Stop doesn't fire when you press Esc, so switch-later.sh checks the transcript
# for an interrupt written after this point.
TRANSCRIPT="$(lb_json_field transcript_path "$INPUT")"
SIZE=0
[ -f "$TRANSCRIPT" ] && SIZE="$(stat -f %z "$TRANSCRIPT")"

nohup bash "$DIR/switch-later.sh" "$RUN" "$TOKEN" "$TRANSCRIPT" "$SIZE" </dev/null >/dev/null 2>&1 &
exit 0

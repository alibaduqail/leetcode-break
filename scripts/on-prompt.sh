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

# Only switch for a prompt you just typed here. Our own settings command never
# runs long work; other slash commands are treated like any prompt.
lb_is_own_command "$(lb_json_field prompt "$INPUT")" && exit 0

FRONT="$(lb_front_app)"
[ -n "$FRONT" ] || exit 0
# Skip a prompt from a session you're not looking at (a scheduled task or a
# background session firing while you're in another app).
[ "$(lb_front_hosts_session)" = no ] && exit 0

# Read how long ago you last pressed a key while the browser is looked up.
exec 3< <(lb_input_idle_ms)
BROWSER="$(lb_browser_id)"
read -r IDLE <&3
exec 3<&-
# Nothing to do if we can't tell which browser, or you're already in it.
[ -n "$BROWSER" ] && [ "$FRONT" != "$BROWSER" ] || exit 0
# Nobody pressed Enter just now: a scheduled task, /loop or a subagent reporting back.
lb_just_typed "$IDLE" || exit 0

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

#!/bin/bash
# Stop / StopFailure / Notification (Claude needs you): cancel a pending switch and,
# if we sent you to LeetCode, switch you back, then remember the problem you were on.
DIR="$(cd "$(dirname "$0")" && pwd)"
. "$DIR/lib.sh"

INPUT="$(cat)"
RUN="$(lb_session_dir "$INPUT")"
[ -n "$RUN" ] && [ -d "$RUN" ] || exit 0

rm -f "$RUN/busy"
[ -f "$RUN/switched" ] || exit 0
rm -f "$RUN/switched"

# Switch back first so you're not kept waiting...
APP="$(cat "$RUN/return-app" 2>/dev/null)"
lb_valid_bundle_id "$APP" && open -b "$APP"

# ...then read the LeetCode tab's URL in the background (it takes a few hundred ms).
BROWSER="$(cat "$RUN/browser" 2>/dev/null)"
nohup bash -c '. "$1/lib.sh"; lb_remember_tab "$2"' _ "$DIR" "$BROWSER" </dev/null >/dev/null 2>&1 &
exit 0

#!/bin/bash
# Tests for leetcode-break. Safe to run anywhere: lsappinfo, open and the "when did
# you last press a key" check are faked (tests/shims), the browser is a fake bundle
# ID, and config lives in a temp folder.
#   bash tests/test.sh
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

export PATH="$ROOT/tests/shims:$PATH"
export XDG_CONFIG_HOME="$TMP/config" TMPDIR="$TMP/run/" OPEN_LOG="$TMP/open.log"
export LEETCODE_BROWSER=com.example.browser FAKE_FRONT_FILE="$TMP/front"
export FAKE_FRONT_PID_FILE="$TMP/front-pid" FAKE_APP_PIDS_FILE="$TMP/app-pids" FAKE_IDLE_FILE="$TMP/idle"
front() { echo "$1" > "$FAKE_FRONT_FILE"; }
front com.example.terminal
# By default you just pressed Enter in the app this session runs in: the front
# app is this script (an ancestor of every hook it starts).
here() { echo $$ > "$FAKE_FRONT_PID_FILE"; : > "$FAKE_APP_PIDS_FILE"; echo 100 > "$FAKE_IDLE_FILE"; }
here
unset LEETCODE_DELAY LEETCODE_URL LEETCODE_BREAK_DISABLED
mkdir -p "$TMPDIR"
: > "$OPEN_LOG"

PASS=0 FAIL=0
ok()   { PASS=$((PASS + 1)); echo "  ok   $1"; }
bad()  { FAIL=$((FAIL + 1)); echo "  FAIL $1"; [ -n "$2" ] && echo "       $2"; }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "expected [$3], got [$2]"; fi; }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1" "[$3] not in [$2]"; fi; }

RUN="$TMPDIR/leetcode-break"
hook() { # SESSION SCRIPT [PROMPT]
  printf '{"session_id":"%s","transcript_path":"%s","hook_event_name":"x","prompt":"%s"}' "$1" "$TMP/$1.jsonl" "${3:-fix the bug}" |
    bash "$ROOT/scripts/$2"
}
files() { ls "$RUN/$1" 2>/dev/null | tr '\n' ' ' | sed 's/ $//'; }
wait_bg() { sleep "${1:-0.5}"; }
cli() { bash "$ROOT/bin/leetcode-break" "$@"; }

echo "hooks"

: > "$OPEN_LOG"; : > "$TMP/a.jsonl"
out="$(hook a on-prompt.sh)"
check "prompt hook prints nothing (stdout goes to Claude)" "$out" ""
wait_bg
has "switches to LeetCode right away by default" "$(cat "$OPEN_LOG")" "open -b com.example.browser https://leetcode.com/problemset/"
check "marks the turn as switched" "$(files a)" "browser busy return-app switched"
: > "$OPEN_LOG"; hook a on-done.sh; wait_bg
has "Stop switches back to where you were" "$(cat "$OPEN_LOG")" "open -b com.example.terminal"
check "Stop clears turn state" "$(files a)" "browser return-app"

: > "$OPEN_LOG"; : > "$TMP/b.jsonl"
LEETCODE_DELAY=1 hook b on-prompt.sh; hook b on-done.sh; wait_bg 1.5
check "fast reply with a delay never switches" "$(cat "$OPEN_LOG")" ""

: > "$OPEN_LOG"; echo '"[Request interrupted by user]" from an earlier turn' > "$TMP/c.jsonl"
LEETCODE_DELAY=1 hook c on-prompt.sh
echo '{"type":"user","message":{"content":"[Request interrupted by user]"}}' >> "$TMP/c.jsonl"
wait_bg 1.5
check "Esc during the delay cancels the switch" "$(cat "$OPEN_LOG")" ""

: > "$OPEN_LOG"; echo '"[Request interrupted by user]" from an earlier turn' > "$TMP/d.jsonl"
hook d on-prompt.sh; wait_bg
has "an interrupt from an earlier turn is ignored" "$(cat "$OPEN_LOG")" "open -b com.example.browser"
hook d on-done.sh

: > "$OPEN_LOG"; : > "$TMP/e.jsonl"
LEETCODE_DELAY=1 hook e on-prompt.sh; front com.example.slack; wait_bg 1.5
check "doesn't pull you away from an app you switched to" "$(cat "$OPEN_LOG")" ""
front com.example.terminal; hook e on-done.sh

: > "$OPEN_LOG"; : > "$TMP/f.jsonl"
front com.example.browser; hook f on-prompt.sh; wait_bg; front com.example.terminal
check "does nothing when you're already in the browser" "$(cat "$OPEN_LOG")$(files f)" ""

: > "$OPEN_LOG"
LEETCODE_BREAK_DISABLED=1 hook g on-prompt.sh; wait_bg
check "does nothing when disabled" "$(cat "$OPEN_LOG")$(files g)" ""

: > "$OPEN_LOG"; : > "$TMP/h.jsonl"
LEETCODE_DELAY=1 hook h on-prompt.sh; T1="$(cat "$RUN/h/busy")"
LEETCODE_DELAY=1 hook h on-prompt.sh; T2="$(cat "$RUN/h/busy")"
if [ "$T1" != "$T2" ]; then ok "a newer prompt replaces the pending switch"; else bad "a newer prompt replaces the pending switch"; fi
wait_bg 1.5
check "only one switch for two quick prompts" "$(grep -c 'com.example.browser' "$OPEN_LOG")" "1"
hook h on-done.sh

: > "$OPEN_LOG"
printf '{"session_id":"../../etc","transcript_path":"/x"}' | bash "$ROOT/scripts/on-prompt.sh"
if [ ! -e "$TMP/etc" ] && [ -d "$RUN/etc" ]; then ok "session id can't escape the run folder"; else bad "session id can't escape the run folder"; fi

echo "only for prompts you typed"

wait_bg; : > "$OPEN_LOG"
hook i on-prompt.sh "/leetcode-break:lc off"; hook i2 on-prompt.sh "/lc 3"; wait_bg
check "the plugin's own settings command never switches" "$(cat "$OPEN_LOG")$(files i)$(files i2)" ""

: > "$OPEN_LOG"; : > "$TMP/j.jsonl"
hook j on-prompt.sh '/code-review\\nplease'; wait_bg
has "other slash commands switch like any prompt" "$(cat "$OPEN_LOG")" "open -b com.example.browser"
hook j on-done.sh

: > "$OPEN_LOG"; : > "$TMP/l.jsonl"
hook l on-prompt.sh "/Users/me/app.py is broken"; wait_bg
has "a prompt that starts with a path still switches" "$(cat "$OPEN_LOG")" "open -b com.example.browser"
hook l on-done.sh

: > "$OPEN_LOG"
echo 999999 > "$FAKE_FRONT_PID_FILE"; echo $$ > "$FAKE_APP_PIDS_FILE"
hook m on-prompt.sh; wait_bg
check "a session in an app you're not looking at doesn't switch" "$(cat "$OPEN_LOG")$(files m)" ""

: > "$OPEN_LOG"; : > "$TMP/n.jsonl"
: > "$FAKE_APP_PIDS_FILE"
hook n on-prompt.sh; wait_bg
has "still switches when the session's app can't be worked out (tmux)" "$(cat "$OPEN_LOG")" "open -b com.example.browser"
hook n on-done.sh; here

: > "$OPEN_LOG"
echo 60000 > "$FAKE_IDLE_FILE"
hook o on-prompt.sh; wait_bg
check "a prompt nobody just typed (scheduled task, /loop) doesn't switch" "$(cat "$OPEN_LOG")$(files o)" ""

: > "$OPEN_LOG"; : > "$TMP/p.jsonl"
: > "$FAKE_IDLE_FILE"
hook p on-prompt.sh; wait_bg
has "still switches when the last key press can't be read" "$(cat "$OPEN_LOG")" "open -b com.example.browser"
hook p on-done.sh; here

echo "url handling"
. "$ROOT/scripts/lib.sh"
check "trims submissions from problem URLs" "$(lb_normalize_url https://leetcode.com/problems/two-sum/submissions/1/?envType=x)" "https://leetcode.com/problems/two-sum/"
check "adds the trailing slash" "$(lb_normalize_url https://leetcode.com/problems/two-sum)" "https://leetcode.com/problems/two-sum/"
check "keeps non-problem pages as they are" "$(lb_normalize_url 'https://leetcode.com/problemset/?difficulty=EASY')" "https://leetcode.com/problemset/?difficulty=EASY"
check "reads the prompt" "$(lb_json_field prompt '{"session_id":"abc","prompt_id":"p1","prompt":"/lc off"}')" "/lc off"
check "reads session id" "$(lb_json_field session_id '{"session_id":"abc","prompt":"say \"session_id\": \"evil\""}')" "abc"

echo "/leetcode-break:lc"
unset LEETCODE_BROWSER
has "no argument shows settings" "$(cli)" "leetcode-break: on"
check "off" "$(cli off)" "leetcode-break is off."
has "status shows off" "$(cli)" "leetcode-break: off"
check "on" "$(cli on)" "leetcode-break is on."
check "a number sets the delay" "$(cli 3)" "Delay: 3s"
check "0 means instant" "$(cli 0)" "Delay: instant"
check "explicit delay form" "$(cli delay 5)" "Delay: 5s"
has "rejects a bad delay" "$(cli delay abc)" "whole number"
check "browser by short name" "$(cli safari)" "Browser: Safari"
check "config stores the bundle ID" "$(lb_config_get browser)" "com.apple.Safari"
has "default goes back to the OS browser" "$(cli default)" "(OS default)"
check "problem by slug" "$(cli two-sum)" "Problem: https://leetcode.com/problems/two-sum/"
check "problem by name" "$(cli Merge Two Sorted Lists)" "Problem: https://leetcode.com/problems/merge-two-sorted-lists/"
check "problem by URL" "$(cli https://leetcode.com/problems/lru-cache/editorial/)" "Problem: https://leetcode.com/problems/lru-cache/"
has "rejects URLs on other sites" "$(cli https://example.com/x)" "isn't on leetcode.com"
check "remembers the problem" "$(lb_last_url)" "https://leetcode.com/problems/lru-cache/"
has "clear forgets it" "$(cli clear)" "Problem cleared"
check "falls back to the problem list" "$(lb_last_url)" "https://leetcode.com/problemset/"
has "unknown input shows help" "$(cli '!!')" "Usage:"

echo
echo "$PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]

#!/bin/bash
# Shared helpers for leetcode-break. Sourced by the hook scripts and bin/leetcode-break.
# macOS only: uses lsappinfo, open -b and AppleScript.

LB_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/leetcode-break"
LB_CONFIG_FILE="$LB_CONFIG_DIR/config"
LB_LAST_URL_FILE="$LB_CONFIG_DIR/last-url"
LB_RUN_DIR="${TMPDIR:-/tmp}/leetcode-break"
LB_DEFAULT_URL="https://leetcode.com/problemset/"
LB_DEFAULT_DELAY=0

# ---------- config ----------

# lb_config_get KEY -> value from the config file, empty if unset
lb_config_get() {
  [ -f "$LB_CONFIG_FILE" ] || return 0
  sed -n "s/^$1=//p" "$LB_CONFIG_FILE" | tail -1
}

# lb_config_set KEY VALUE  (empty VALUE removes the key)
lb_config_set() {
  mkdir -p "$LB_CONFIG_DIR"
  local tmp="$LB_CONFIG_FILE.tmp.$$"
  {
    [ -f "$LB_CONFIG_FILE" ] && grep -v "^$1=" "$LB_CONFIG_FILE"
    [ -n "$2" ] && printf '%s=%s\n' "$1" "$2"
  } > "$tmp"
  mv "$tmp" "$LB_CONFIG_FILE"
}

lb_enabled() {
  [ "$(uname)" = Darwin ] || return 1
  case "${LEETCODE_BREAK_DISABLED:-}" in ''|0|false) ;; *) return 1 ;; esac
  [ "$(lb_config_get enabled)" = off ] && return 1
  return 0
}

# The page to open when there's no remembered problem. Env var beats config.
lb_home_url() {
  local u="${LEETCODE_URL:-$(lb_config_get url)}"
  case "$u" in http://*|https://*) echo "$u" ;; *) echo "$LB_DEFAULT_URL" ;; esac
}

# Host used to recognise "the LeetCode tab", taken from the home URL.
lb_match_host() {
  lb_home_url | sed -E 's#^[a-zA-Z]+://([^/?#]+).*#\1#; s#^www\.##'
}

lb_delay() {
  local d="${LEETCODE_DELAY:-$(lb_config_get delay)}"
  case "$d" in ''|*[!0-9]*) d=$LB_DEFAULT_DELAY ;; esac
  echo "$d"
}

# ---------- remembered problem ----------

# Trim problem URLs back to the problem itself:
#   https://leetcode.com/problems/two-sum/submissions/123/?envType=x -> https://leetcode.com/problems/two-sum/
lb_normalize_url() {
  echo "$1" | sed -E 's#^(https?://[^/]+/problems/[^/?#]+).*#\1/#'
}

lb_last_url() {
  local u host
  host="$(lb_match_host)"
  [ -f "$LB_LAST_URL_FILE" ] && u="$(head -1 "$LB_LAST_URL_FILE")"
  case "$u" in
    http://*"$host"*|https://*"$host"*) echo "$u" ;;
    *) lb_home_url ;;
  esac
}

lb_save_url() {
  local u
  u="$(lb_normalize_url "$1")"
  case "$u" in http://*"$(lb_match_host)"*|https://*"$(lb_match_host)"*) ;; *) return 0 ;; esac
  mkdir -p "$LB_CONFIG_DIR"
  printf '%s\n' "$u" > "$LB_LAST_URL_FILE"
}

# ---------- apps & browsers ----------

lb_valid_bundle_id() { [[ "$1" =~ ^[A-Za-z0-9.-]+$ ]]; }

# Bundle ID of the frontmost app (no Automation permission needed).
lb_front_app() {
  lsappinfo info -only bundleid "$(lsappinfo front)" 2>/dev/null |
    sed -nE 's/.*"CFBundleIdentifier"="([^"]*)".*/\1/p'
}

# ---------- did you just type this prompt? ----------
# UserPromptSubmit also fires for prompts nobody typed (scheduled tasks, /loop,
# subagents reporting back, messages from other sessions) and the hook input
# doesn't say which, so on-prompt.sh checks that you're really here.

# A prompt counts as typed if a key or click landed within this many ms.
LB_TYPED_WITHIN_MS=5000

# lb_is_own_command PROMPT -> true for this plugin's own settings command, which
# never runs long work. PROMPT is the raw JSON string, so a newline after the
# name shows up as a backslash.
lb_is_own_command() {
  case "$1" in
    /leetcode-break:lc|/leetcode-break:lc[\ \\]*|/lc|/lc[\ \\]*) return 0 ;;
  esac
  return 1
}

# Is the frontmost app the one this Claude session runs in? Prints yes, no, or
# unknown. Unknown means no app is among this process's ancestors, which is what
# tmux, iTerm2 and ssh look like: they detach the shell from the window showing it.
lb_front_hosts_session() {
  local front chain p
  front="$(lsappinfo info -only pid "$(lsappinfo front)" 2>/dev/null | sed -nE 's/.*"pid"=([0-9]+).*/\1/p')"
  if [ -z "$front" ]; then echo unknown; return 0; fi
  chain="$(ps -axo pid=,ppid= | awk -v p=$$ '{pp[$1]=$2} END{while (p > 1 && n++ < 64) {print p; p = pp[p]}}')"
  for p in $chain; do
    if [ "$p" = "$front" ]; then echo yes; return 0; fi
  done
  for p in $chain; do
    if [ -n "$(lsappinfo find pid="$p" 2>/dev/null)" ]; then echo no; return 0; fi
  done
  echo unknown
}

# Milliseconds since the last key press or mouse click (mouse movement and
# scrolling don't count). Empty if it can't be read.
lb_input_idle_ms() {
  osascript -l JavaScript -e '
    ObjC.import("CoreGraphics");
    const key = $.CGEventSourceSecondsSinceLastEventType(0, 10);
    const click = $.CGEventSourceSecondsSinceLastEventType(0, 1);
    String(Math.round(Math.min(key, click) * 1000))' 2>/dev/null
}

# lb_just_typed IDLE_MS -> false only when we know nobody pressed a key just now.
lb_just_typed() {
  case "$1" in ''|*[!0-9]*) return 0 ;; esac
  [ "$1" -le "$LB_TYPED_WITHIN_MS" ]
}

# lsappinfo answers in ~15 ms; asking via osascript takes ~70.
lb_app_running() {
  lb_valid_bundle_id "$1" || return 1
  [ -n "$(lsappinfo find bundleid="$1" 2>/dev/null)" ]
}

lb_default_browser_id() {
  osascript -l JavaScript -e '
    ObjC.import("AppKit");
    const u = $.NSWorkspace.sharedWorkspace.URLForApplicationToOpenURL($.NSURL.URLWithString("https://leetcode.com"));
    u.isNil() ? "" : $.NSBundle.bundleWithURL(u).bundleIdentifier.js' 2>/dev/null
}

# Bundle ID of the browser to use: LEETCODE_BROWSER, then config, then the OS default.
# Accepts an app name ("Google Chrome", "Safari") or a bundle ID.
lb_browser_id() {
  local want="${LEETCODE_BROWSER:-$(lb_config_get browser)}" bid=""
  want="${want//\"/}"
  if [ -n "$want" ] && [ "$want" != default ]; then
    if [[ "$want" == *.* && "$want" != *" "* ]]; then
      bid="$want"
    else
      bid="$(osascript -e "id of app \"$want\"" 2>/dev/null)"
    fi
  fi
  [ -n "$bid" ] || bid="$(lb_default_browser_id)"
  lb_valid_bundle_id "$bid" && echo "$bid"
}

# How we can talk to this browser's tabs.
lb_browser_kind() {
  case "$1" in
    com.google.Chrome|com.google.Chrome.*|com.brave.Browser|com.brave.Browser.*|\
    com.microsoft.edgemac|com.microsoft.edgemac.*|com.vivaldi.Vivaldi|org.chromium.Chromium)
      echo chromium ;;
    com.apple.Safari|com.apple.SafariTechnologyPreview) echo safari ;;
    company.thebrowser.dia) echo dia ;;
    company.thebrowser.Browser) echo arc ;;
    *) echo generic ;;
  esac
}

# Where an app is installed, from LaunchServices (works even with Spotlight off).
lb_app_path() {
  lb_valid_bundle_id "$1" || return 0
  osascript -l JavaScript -e '
    ObjC.import("AppKit");
    function run(argv) {
      const u = $.NSWorkspace.sharedWorkspace.URLForApplicationWithBundleIdentifier(argv[0]);
      return u.isNil() ? "" : u.path.js;
    }' "$1" 2>/dev/null
}

lb_app_name() {
  local p
  p="$(lb_app_path "$1")"
  if [ -n "$p" ]; then basename "$p" .app; else echo "$1"; fi
}

# lb_tab BID MODE   MODE is "find" (just read) or "focus" (bring it forward)
# Finds the LeetCode tab, preferring the remembered problem, and prints its URL
# (empty if there's no LeetCode tab). Only call this when the browser is running,
# because talking to it over AppleScript launches it otherwise.
lb_tab() {
  local bid="$1" mode="$2" kind focus_cmd
  lb_valid_bundle_id "$bid" || return 0
  kind="$(lb_browser_kind "$bid")"
  case "$kind" in
    chromium) focus_cmd='set active tab index of bestW to bestI
      try
        set minimized of bestW to false
      end try
      set index of bestW to 1' ;;
    safari) focus_cmd='set current tab of bestW to tab bestI of bestW
      try
        set miniaturized of bestW to false
      end try
      set index of bestW to 1' ;;
    dia) focus_cmd='focus (tab bestI of bestW)' ;;
    arc) focus_cmd='tell (tab bestI of bestW) to select
      set index of bestW to 1' ;;
    *) return 0 ;;
  esac
  osascript - "$(lb_last_url)" "$(lb_match_host)" "$mode" 2>/dev/null <<EOF
on run argv
  set lbSaved to item 1 of argv
  set lbHost to item 2 of argv
  set doFocus to (item 3 of argv is "focus")
  tell application id "$bid"
    set best to ""
    set bestW to missing value
    set bestI to 0
    repeat with w in windows
      -- One request per window for all its URLs; asking tab by tab is ~2x slower.
      set urls to URL of tabs of w
      repeat with i from 1 to count of urls
        set u to item i of urls
        if u is not missing value and u contains lbHost then
          if best is "" or u starts with lbSaved then
            set best to u
            set bestW to w
            set bestI to i
          end if
        end if
      end repeat
    end repeat
    if best is "" then return ""
    if doFocus then
      $focus_cmd
      activate
    end if
    return best
  end tell
end run
EOF
}

# Bring the LeetCode tab forward: focus it if it's open, reopen the last
# problem if it was closed, start the browser if it isn't running.
# Optional BID skips looking the browser up again.
lb_show_leetcode() {
  local bid="${1:-$(lb_browser_id)}" url
  [ -n "$bid" ] || return 0
  if ! lb_app_running "$bid"; then
    open -b "$bid" "$(lb_last_url)"
    return 0
  fi
  if [ "$(lb_browser_kind "$bid")" = generic ]; then
    # Can't see tabs in this browser: just bring it forward.
    open -b "$bid"
    return 0
  fi
  url="$(lb_tab "$bid" focus)"
  if [ -n "$url" ]; then
    lb_save_url "$url"
  else
    open -b "$bid" "$(lb_last_url)"
  fi
}

# Remember which problem the LeetCode tab is on, without switching to it.
lb_remember_tab() {
  local bid="${1:-$(lb_browser_id)}" url
  [ -n "$bid" ] && lb_app_running "$bid" || return 0
  url="$(lb_tab "$bid" find)"
  [ -n "$url" ] && lb_save_url "$url"
  return 0
}

# ---------- hook input ----------

# lb_json_field KEY JSON -> string value of a top-level field (no jq on stock macOS)
lb_json_field() {
  printf '%s' "$2" | tr -d '\n' | sed -nE "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"([^\"]*)\".*/\1/p"
}

# Per-session runtime folder, from the hook's stdin JSON.
lb_session_dir() {
  local sid
  sid="$(lb_json_field session_id "$1" | tr -cd 'A-Za-z0-9_-')"
  [ -n "$sid" ] && echo "$LB_RUN_DIR/$sid"
}

# leetcode-break

[![CI](https://github.com/alibaduqail/leetcode-break/actions/workflows/ci.yml/badge.svg)](https://github.com/alibaduqail/leetcode-break/actions/workflows/ci.yml)

A Claude Code plugin that turns Claude's thinking time into LeetCode time.

When you send Claude a prompt, your screen switches to your LeetCode tab. When Claude finishes, or needs you to approve something, it switches back to wherever you were: Terminal, iTerm, VS Code or the Claude desktop app.

- **It switches instantly.** If quick replies bounce you around too much, add a short wait with `delay 2`: you then switch only if Claude is still working after 2 seconds.
- **It remembers your problem.** If you have a LeetCode tab open, it switches to that tab. If you closed it, it reopens the last problem you were on.
- **It uses your browser.** That's your OS default unless you pick one.
- **It stays out of the way.** It never pulls you away from an app you switched to yourself, and it does nothing if you press Esc to interrupt Claude.

macOS only.

## Install

In Claude Code:

```
/plugin marketplace add alibaduqail/leetcode-break
/plugin install leetcode-break@leetcode-break
```

Then start a new session. The first time it switches, macOS asks whether your terminal (or the Claude app) may control your browser. Click **OK**. To get that prompt out of the way, run `/leetcode-break:lc open`.

## Settings

`/leetcode-break:lc` takes one word, and works out what you meant:

| Type | What it does |
|---|---|
| `/leetcode-break:lc` | Show settings |
| `/leetcode-break:lc off` / `on` | Pause or resume switching |
| `/leetcode-break:lc 2` | Wait 2 seconds before switching, so quick replies don't bounce you. `0` = instantly (the default) |
| `/leetcode-break:lc safari` | Use Safari. Also `chrome`, `dia`, `arc`, `brave`, `edge`, `vivaldi`, `firefox`, `zen` |
| `/leetcode-break:lc default` | Use your OS default browser |
| `/leetcode-break:lc two-sum` | Come back to this problem. A name like `two sum` or a URL works too |
| `/leetcode-break:lc daily` | Come back to today's daily question |
| `/leetcode-break:lc clear` | Forget the problem and open the problem list instead |
| `/leetcode-break:lc open` | Switch to LeetCode right now |

For a browser that isn't listed, use `/leetcode-break:lc browser "App Name"`. To change the page opened when no problem is remembered, use `/leetcode-break:lc url <url>`.

Settings are saved in `~/.config/leetcode-break/config`. Environment variables override them, which is handy in the `env` block of `~/.claude/settings.json`:

| Variable | Example |
|---|---|
| `LEETCODE_BROWSER` | `Safari`, `Brave Browser`, or a bundle ID |
| `LEETCODE_DELAY` | `3` |
| `LEETCODE_URL` | `https://leetcode.com/problemset/` |
| `LEETCODE_BREAK_DISABLED` | `1` |

## Browser support

| Browser | Finds your LeetCode tab and reopens it if closed |
|---|---|
| Chrome, Brave, Edge, Vivaldi, Chromium | Yes |
| Safari | Yes |
| Dia | Yes |
| Arc | Yes |
| Firefox and others | No. These browsers don't let scripts see their tabs, so the plugin brings the browser forward and opens your last problem only if the browser wasn't running. Set the problem yourself with `/leetcode-break:lc two-sum`. |

## How it works

All of this happens through [Claude Code hooks](https://code.claude.com/docs/en/hooks):

- **`UserPromptSubmit`** records which app you're in, then starts a background timer.
- **Right away** (or after your delay, if you set one), if Claude is still working, you weren't interrupted and you haven't switched apps yourself, it switches to the LeetCode tab. If you have several LeetCode tabs, it prefers the one with your remembered problem.
- **`Stop`, `StopFailure` and `Notification`** (permission prompts and questions) save the problem your LeetCode tab is on, then switch you back.

It sends no data anywhere. The only network request is `daily`, which asks leetcode.com for today's question. The plugin keeps two files of its own: `~/.config/leetcode-break/` for your settings and last problem, and `$TMPDIR/leetcode-break/` for state while a prompt is running.

## Local development

```
git clone https://github.com/alibaduqail/leetcode-break
cd leetcode-break
bash tests/test.sh
claude plugin validate .
claude plugin marketplace add ./
claude plugin install leetcode-break@leetcode-break
```

The tests fake `lsappinfo` and `open`, so they never switch your screen or touch your settings. Start a new Claude Code session after you change the hooks.

CI runs shellcheck, the tests, an AppleScript compile check for each installed browser, and `claude plugin validate --profile directory` on every push and pull request.

## Releasing

This repo is its own marketplace, so whatever is on `main` is what people install. To ship a version:

1. Bump `version` in `.claude-plugin/plugin.json` (for example to `0.2.0`), so installed copies see an update.
2. Commit and push to `main`.
3. Tag it and push the tag: `git tag v0.2.0 && git push origin v0.2.0`.

The Release workflow checks that the tag matches the version, runs the tests, and publishes a GitHub release. Users update with `/plugin marketplace update leetcode-break`.

## Uninstall

```
/plugin uninstall leetcode-break@leetcode-break
rm -rf ~/.config/leetcode-break
```

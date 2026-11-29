<p align="center">
  <img src=".claude-plugin/icon.png" width="112" alt="">
</p>

<h1 align="center">leetcode-break</h1>

<p align="center">
  <b>Grind LeetCode while Claude thinks.</b><br>
  A Claude Code plugin that flips you to your LeetCode tab while Claude works, then back when it's done.
</p>

<p align="center">
  <a href="https://github.com/alibaduqail/leetcode-break/actions/workflows/ci.yml"><img src="https://github.com/alibaduqail/leetcode-break/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="https://github.com/alibaduqail/leetcode-break/releases/latest"><img src="https://img.shields.io/github/v/release/alibaduqail/leetcode-break?color=1b1b1f" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/platform-macOS-1b1b1f" alt="macOS">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/alibaduqail/leetcode-break?color=1b1b1f" alt="MIT license"></a>
</p>

---

Send Claude a prompt and your screen switches to LeetCode. When Claude finishes, or needs you to approve something, you're switched straight back to Terminal, iTerm, VS Code or the Claude desktop app, wherever you were.

- **Instant.** Switches the moment you send a prompt, and back in about a tenth of a second.
- **Remembers your problem.** Finds your open LeetCode tab, or reopens the problem you were on if you closed it.
- **Uses your browser.** Your OS default unless you pick another.
- **Stays out of the way.** Never pulls you away from an app you switched to yourself, and does nothing when you press Esc.

## Install

In Claude Code:

```
/plugin marketplace add alibaduqail/leetcode-break
/plugin install leetcode-break@leetcode-break
```

Start a new session and send a prompt. The first time, macOS asks whether your terminal (or the Claude app) may control your browser: click **OK**. To get that prompt out of the way early, run `/leetcode-break:lc open`.

## Usage

`/leetcode-break:lc` takes one word and works out what you meant:

| Command | What it does |
|---|---|
| `/leetcode-break:lc` | Show settings |
| `/leetcode-break:lc off` · `on` | Pause or resume switching |
| `/leetcode-break:lc two-sum` | Come back to this problem (a name like `two sum` or a URL works too) |
| `/leetcode-break:lc daily` | Come back to today's daily question |
| `/leetcode-break:lc clear` | Forget the problem and open the problem list instead |
| `/leetcode-break:lc safari` | Use Safari. Also `chrome`, `dia`, `arc`, `brave`, `edge`, `vivaldi`, `firefox`, `zen` |
| `/leetcode-break:lc default` | Use your OS default browser |
| `/leetcode-break:lc 2` | Wait 2 seconds before switching, so quick replies don't bounce you (`0` = instant, the default) |
| `/leetcode-break:lc open` | Switch to LeetCode right now |

<details>
<summary>More settings</summary>

- **A browser that isn't listed:** `/leetcode-break:lc browser "App Name"`
- **The page opened when no problem is remembered:** `/leetcode-break:lc url <url>`

Settings live in `~/.config/leetcode-break/config`. Environment variables override them, for example in the `env` block of `~/.claude/settings.json`:

| Variable | Example |
|---|---|
| `LEETCODE_BROWSER` | `Safari`, `Brave Browser`, or a bundle ID |
| `LEETCODE_DELAY` | `3` |
| `LEETCODE_URL` | `https://leetcode.com/problemset/` |
| `LEETCODE_BREAK_DISABLED` | `1` |

</details>

## Browser support

| Browser | Finds your LeetCode tab | Reopens it if closed |
|---|:---:|:---:|
| Chrome · Brave · Edge · Vivaldi · Chromium | ✓ | ✓ |
| Safari | ✓ | ✓ |
| Dia | ✓ | ✓ |
| Arc | ✓ | ✓ |
| Firefox · Zen · others | — | when not running |

Firefox and similar browsers don't let scripts see their tabs, so the plugin just brings them to the front. Set the problem yourself with `/leetcode-break:lc two-sum`.

## How it works

```mermaid
sequenceDiagram
    actor You
    participant CC as Claude Code
    participant LB as leetcode-break
    participant B as Browser
    You->>CC: send a prompt
    CC->>LB: UserPromptSubmit hook
    LB->>LB: remember the app you're in
    LB->>B: focus the LeetCode tab (or reopen it)
    Note over You,B: you work on LeetCode
    CC->>LB: Stop hook (or a permission prompt)
    LB->>You: switch back to where you were
    LB->>B: note which problem you're on
```

Everything runs through [Claude Code hooks](https://code.claude.com/docs/en/hooks) and a few small shell scripts. It doesn't switch if you've already moved to another app or pressed Esc, and with a delay set it skips replies that finish in time.

**Privacy:** it sends nothing anywhere. The only network request is `daily`, which asks leetcode.com for today's question. It keeps settings and your last problem in `~/.config/leetcode-break/`, and state for the current prompt in `$TMPDIR/leetcode-break/`.

## Uninstall

```
/plugin uninstall leetcode-break@leetcode-break
rm -rf ~/.config/leetcode-break
```

## Contributing

Bug reports and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md) for local setup, tests and how releases work.

## Credits

Icon: [“Programming Browser”](https://www.streamlinehq.com/icons/pixel) from **Pixel Mono** by [Streamline](https://www.streamlinehq.com), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Redrawn as a pixel grid and placed on a background.

Not affiliated with LeetCode or Anthropic.

## License

[MIT](LICENSE)

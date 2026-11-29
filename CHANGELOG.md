# Changelog

## 0.2.0 (2026-11-28)

- Only switches for prompts you just typed: scheduled tasks, `/loop` runs, subagents reporting back and sessions in an app you're not looking at no longer flip you to LeetCode
- `/leetcode-break:lc` itself no longer switches you
- Privacy section spelling out what the plugin reads and stores
- Plugin directory listing fields (display name, icon, docs, support and privacy links)

## 0.1.1 (2026-11-28)

- Plugin icon (Pixel Mono "Programming Browser" by Streamline, CC BY 4.0)
- Tidier README, contributing guide, issue and pull request templates

## 0.1.0 (2026-11-28)

First release.

- Switches to your LeetCode tab when you send Claude a prompt, and back when Claude finishes or needs you
- Uses your OS default browser or one you pick; finds and reopens your LeetCode tab in Chrome-family browsers, Safari, Dia and Arc
- Remembers the problem you were on
- Skips the switch when you press Esc or have moved to another app; optional delay
- `/leetcode-break:lc` to turn it on or off, pick a browser, set a delay or choose a problem

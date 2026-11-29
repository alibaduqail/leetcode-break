# Contributing

Thanks for helping out! Issues and pull requests are welcome.

## Project layout

| Path | What's there |
|---|---|
| `.claude-plugin/` | Plugin manifest, marketplace manifest and icon |
| `hooks/hooks.json` | Which scripts run on which Claude Code hook |
| `scripts/` | The hook scripts and `lib.sh`, which they all share |
| `bin/leetcode-break` | The settings command behind `/leetcode-break:lc` |
| `commands/lc.md` | The `/leetcode-break:lc` slash command |
| `tests/` | Test suite, with fake `lsappinfo`, `open` and `osascript` commands |
| `assets/` | Icon SVG and the GitHub social preview image |

## Local setup

```
git clone https://github.com/alibaduqail/leetcode-break
cd leetcode-break
claude plugin marketplace add ./
claude plugin install leetcode-break@leetcode-break
```

The installed plugin reads straight from your clone. Script changes apply immediately, while hook changes need a new Claude Code session.

## Checks

```
bash tests/test.sh
shellcheck -S warning -x scripts/*.sh bin/leetcode-break tests/test.sh tests/shims/*
claude plugin validate . --profile directory
```

The tests fake `lsappinfo`, `open` and the key press check in `osascript`, so they never switch your screen or touch your settings. CI runs all three on every push and pull request, plus a check that the tab-finding AppleScript compiles for each browser installed on the runner.

When you add a browser, add its bundle ID to `lb_browser_kind` in `scripts/lib.sh` and its short name to `browser_alias` in `bin/leetcode-break`.

## Releasing

This repo is its own marketplace, so whatever is on `main` is what people install.

1. Bump `version` in `.claude-plugin/plugin.json` so installed copies see an update, and add an entry to `CHANGELOG.md`.
2. Commit and push to `main`.
3. Tag and push: `git tag v0.2.0 && git push origin v0.2.0`.

The Release workflow checks that the tag matches the version, runs the tests and publishes a GitHub release. Users update with `/plugin marketplace update leetcode-break`.

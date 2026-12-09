# Diffloom

A macOS menu bar app that gathers what your Claude Code and Codex sessions changed into
one review.

When several coding agents work at once, each can be right on its own while nobody checks
their changes against each other. Diffloom is for that check: one review, instead of a
`git diff` in every terminal.

## What it does

- Shows each session as working, needs you, done or ended.
- Groups related changes across sessions and says why.
- Flags two agents editing one file, leaked secrets, weakened tests, `git push` and other risks.
- Lets you mark a group reviewed, revert a file or hunk with a backup, or copy a prompt
  that sends the fix back to the agent.

## How it works

Diffloom does not launch or control agents. It listens to them.

1. **Hooks** in each agent report when a session starts, edits a file or stops. They never
   block or fail the agent.
2. **A local record** notes which session touched which file, and `git` supplies the diffs.
3. **Grouping** joins files that one prompt touched, files that use each other's code, and
   tests with their source.
4. **Risk rules** colour each group red, yellow or green.

Everything runs on your Mac, with no account and no telemetry. The one exception is an
optional AI review, off by default, which sends one group's diff when you click.

## What is for sale

Diffloom for Mac (macOS 14 or later), for developers who run coding agents. Free during
early access, with a paid plan later.

## Install

1. Open the DMG and drag Diffloom to Applications, then open it. It lives in the menu bar.
2. The Welcome window checks that git works, shows the exact change it would make to
   Claude Code's and Codex's settings (with a backup first), sends a test event and asks
   for notification permission. Nothing is written until you press Install.
3. Start an agent session in a repository. Its first group appears in the menu bar.

### First launch: macOS may block it

Diffloom is not yet notarized by Apple (that needs a paid Apple Developer account), so the
first time you open a downloaded copy, macOS shows a warning such as "Apple could not
verify Diffloom is free of malware". This is expected. It is not a sign the app is broken.
You approve it once and macOS remembers.

**macOS 15 (Sequoia) and later**

1. Drag Diffloom to Applications and open it. When the warning appears, click **Done**
   (not "Move to Trash").
2. Open **System Settings → Privacy & Security** and scroll down to **Security**.
3. Next to "Diffloom was blocked to protect your Mac", click **Open Anyway**.
4. Confirm with your password or Touch ID, then click **Open Anyway** once more.

**macOS 14 (Sonoma)**

1. In Applications, right-click (or Control-click) Diffloom and choose **Open**.
2. In the dialog, click **Open**. If there is no Open button, use the steps above.

**From Terminal (any version)**

```
xattr -dr com.apple.quarantine /Applications/Diffloom.app
```

Then open the app as usual. This only clears the "downloaded from the internet" mark on
Diffloom. Do it only for a copy you downloaded from the official Diffloom page or release.

After it opens once, you will not see the warning again for that copy. A new version
that you download may show it once more.

To remove it: Preferences, "Uninstall Diffloom…", then drag the app to the Trash.

To build a DMG yourself: `scripts/build-release.sh --adhoc` (not notarized, so users need Open Anyway), or with
`DEVELOPER_ID` and `NOTARY_PROFILE` set, `scripts/build-release.sh` (signed and notarized).

Until the app is notarized, ship the `--adhoc` DMG and keep the "First launch" note above
next to every download link. Once it is notarized, delete that note here, on the download
page (`web/app/download/page.tsx`) and in the FAQ (`web/lib/faq.ts`).

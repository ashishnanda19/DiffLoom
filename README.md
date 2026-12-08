# Diffloom

A macOS menu bar app that gathers what your Claude Code and Codex sessions changed into
one review.

> In development. This repository holds the [landing page](web/) and the
> [specification](docs/SPEC.md). The app itself is not built yet.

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

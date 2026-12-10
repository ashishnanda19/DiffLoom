# Diffloom specification

Taken from docs/Diffloom-build-plan.pdf (product, architecture, core logic and agent
integrations). Where the "Amendments" section at the end differs from the text above it,
the amendment wins.

## What we are building

Diffloom is a macOS menu bar app that collects everything your Claude Code and Codex
sessions changed, groups the related changes into one review, and flags the risky or
conflicting ones. You review one group in one window instead of opening a terminal per
agent and running `git diff` in each.

**The problem.** Each agent is correct inside its own slice, but nobody checks the slices
against each other.

**Worked example.** Agent A builds `applyCoupon()` in `coupon.js`. Agent B adds a coupon
box to `checkout.js` that calls it. Agent C writes `coupon.test.js`. The menu bar shows
one badge. One group, "Coupon feature", shows A, B and C side by side, with the link from
B's call to A's function. The negative-discount catch needs the optional AI review
(Phase 9). Rules alone catch the cheaper problems: a touched `.env`, a disabled test, a
file two agents both edited.

### Version 1 scope
- Receive events from Claude Code first, Codex second, through their hooks.
- Show per-session status: working, needs you, done, ended.
- Show changed files per session and group related changes across sessions.
- Detect files edited by more than one session and flag them.
- Apply risk rules and show red, yellow or green on each group.
- Actions: mark reviewed, revert a file or hunk with an automatic backup, copy a
  ready-made "send back" prompt.

### Not in version 1
No IDE, no code editing, no kanban board. No launching or orchestrating agents. No cloud,
accounts or telemetry. No Windows or Linux.

It must also be useful with one agent: show exactly what it touched, flag a disabled test
or a changed `.env`, and say when it ran `git push`.

## Architecture

Hooks feed events and git feeds diffs; two pure functions make the review.

Agents -> Hook shim -> Event listener -> Normalizer -> Store -> Git service -> Grouper ->
Risk engine -> Menu bar UI -> Actions

| Component | Job | Lives in |
|---|---|---|
| Hook shim | Forwards event JSON to the app, always exits 0 quickly | scripts/diffloom-hook |
| Event listener | HTTP on 127.0.0.1, token protected; replays the spool on launch | App |
| Normalizer | Both vendors' payloads into one event schema | Core, pure |
| Store | SQLite: sessions, events, file touches, review state | Core |
| Session tracker | Events to working, needs you, done, ended, stale | Core, pure |
| Git service | Repos, worktrees, baselines, diffs via `git` | Core |
| Grouper | Clusters changed files into review groups | Core, pure |
| Risk engine | Rules returning flags per file and per group | Core, pure |
| Actions | Mark reviewed, revert with backup, send-back prompt | Core |
| UI | Menu bar badge, group list, group detail, diff view | App |
| AI reviewer (optional) | One group's diff to `claude -p` | Core, Phase 9 |

**Attribution.** A hook says session S edited a file: that is a touch. When the session
stops, diff the touched files against its baseline. For shell commands, compare
`git status` before and after and attribute new changes to that session. `git diff` alone
cannot separate two sessions in one working tree; the touch ledger does.

**Project, workspace, session.** A project is a git repository (its common git dir). A
workspace is one working tree of it. A session is one agent run in a workspace. Grouping
works across workspaces of the same project.

**Stack.** Swift 6, SwiftUI `MenuBarExtra`, macOS 14+. XcodeGen plus a local Swift
package. SQLite through GRDB (the only dependency). The `git` binary. Network.framework
listener on loopback. Developer ID signed and notarized DMG, not the App Store.

## Core logic

### Baseline
At `SessionStart` record `git rev-parse HEAD`. The review diff is baseline against the
working tree, limited to touched files. (Amended: see A1 to A3.)

### Grouping
Each changed file is a node. Edges of weight 3 or more merge files (union-find). Files
with no strong edge go into "Other changes".

| Signal | Weight |
|---|---|
| Same user prompt (`prompt_id` or `turn_id`) touched both | 4 |
| File A references a symbol added or changed in file B | 4 |
| Test and source by naming (`coupon.test.js`, `tests/test_coupon.py`) | 3 |
| Same session touched both | 3 (amended: 2, see A7) |
| Same folder, edited within 10 minutes | 1 |

Group label: first line of the earliest user prompt among the group's sessions, cut to 60
characters. Every group lists why files were joined ("checkout.js references applyCoupon
from coupon.js"). References are found with simple regular expressions for JavaScript,
TypeScript, Python and Swift.

### Overlap detection
- **Yellow:** same file, different regions.
- **Red:** overlapping lines.
- **Red, undo:** a later session's edit removes text an earlier one just added
  (`old_string` / `new_string` chain).

### Risk rules

| Id | Trigger | Severity |
|---|---|---|
| R1 | Sensitive file: `.env*`, `*.pem`, `*.key`, `id_rsa*`, `credentials*`, `secrets*` | Critical |
| R2 | Secret-looking text added: `AKIA`, `sk-` keys, `BEGIN PRIVATE KEY` | Critical |
| R3 | Tests weakened: assertions removed, `.skip`, `xit`, `@pytest.mark.skip`, `#[ignore]` added, test file deleted | Critical |
| R4 | Publishing or pushing command: `git push`, `npm publish`, `terraform apply` | Critical |
| R5 | CI or infrastructure: `.github/workflows`, `Dockerfile`, Terraform, Kubernetes | Warning |
| R6 | Dependencies: `package.json`, `requirements*.txt`, `Package.swift`, large lockfile change | Warning |
| R7 | Migration or schema file touched | Warning |
| R8 | Destructive pattern added: `rm -rf`, `DROP TABLE`, `chmod 777`, curl piped into sh | Warning |
| R9 | Large deletion: over 200 lines or over 40 percent of a file | Warning |
| R10 | Money-sensitive: payment, billing, price, discount, coupon, checkout | Review carefully |

Group colour: **red** on any critical flag or red overlap, **yellow** if only warnings
(amended: also R10, see A5), **green** if nothing fired and every session is done.

### Session status

| State | Entered by |
|---|---|
| Working | `UserPromptSubmit`, `PreToolUse`, `PostToolUse` |
| Needs you | `Notification` or `PermissionRequest` (amended: see A6) |
| Done | `Stop` |
| Ended | `SessionEnd` |
| Stale | No event for 15 minutes and not ended |

A group is ready for review when every session in it is done, ended or stale. A running
session's diff shows as "in progress".

## Agent integrations

### Claude Code
Events: `SessionStart`, `UserPromptSubmit`, `PreToolUse`, `PostToolUse`, `Notification`,
`Stop`, `SubagentStop`, `SessionEnd`. Common fields include `session_id`, `prompt_id`
(absent until the first user input), `transcript_path`, `cwd`, `hook_event_name`; tool
events add `tool_name`, `tool_input`, `tool_use_id`. Settings: `~/.claude/settings.json`
or `.claude/settings.json`; shape is event, then matcher group, then handlers. Command:
`$HOME/.diffloom/bin/diffloom-hook claude`. Do not trust tool names from memory: capture
real payloads first (Phase 1).

### Codex
Events include `SessionStart`, `UserPromptSubmit`, `PreToolUse`, `PermissionRequest`,
`PostToolUse`, `Stop`, `SubagentStop`, `SessionEnd`. Common fields: `session_id`,
`transcript_path`, `cwd`, `hook_event_name`, `model`; turn-scoped events add `turn_id`.
File edits arrive as `apply_patch`, shell as `Bash`. Hooks come from
`~/.codex/hooks.json`, `config.toml` and the repo's `.codex/`; new or changed hooks must
be trusted with `/hooks`. Tell the user; never bypass it. Hooks are on by default
(`[features] hooks = false` disables them). There is no `Notification` event.

### Normalized event

```json
{
  "v": 1, "agent": "claude", "session_id": "abc123", "turn_id": "550e8400",
  "event": "post_tool_use", "ts": "2026-12-09T10:15:00Z",
  "cwd": "/Users/me/shop", "repo_root": "/Users/me/shop",
  "tool": "edit", "tool_name": "Edit", "files": ["src/coupon.js"],
  "command": null, "prompt": null, "edit": { "old": "...", "new": "..." }
}
```

`event`: `session_start`, `prompt`, `pre_tool_use`, `post_tool_use`, `needs_input`,
`stop`, `session_end`. `tool`: `edit`, `shell`, `other`. `repo_root` is resolved by the
app, not the shim.

### Shim (reference, before amendment A4)

```bash
#!/bin/bash
AGENT="${1:-claude}"
DIR="$HOME/Library/Application Support/Diffloom"
PAYLOAD="$(cat)"
mkdir -p "$DIR/spool"
if [ -f "$DIR/port" ] && [ -f "$DIR/token" ]; then
  printf '%s' "$PAYLOAD" | curl -s -m 1 -X POST \
    -H "X-DL-Agent: $AGENT" -H "X-DL-Token: $(cat "$DIR/token")" \
    -H "Content-Type: application/json" --data-binary @- \
    "http://127.0.0.1:$(cat "$DIR/port")/event" >/dev/null 2>&1 && exit 0
fi
printf '{"agent":"%s","payload":%s}\n' "$AGENT" "$(printf '%s' "$PAYLOAD" | tr -d '\n')" >> "$DIR/spool/events.jsonl"
exit 0
```

### Installer rules
1. Back up the settings file with a timestamp before any change.
2. Merge, never overwrite. Our entries are those whose command contains `diffloom-hook`.
3. Preview the exact change and ask before writing.
4. One-click uninstall.

## Amendments

Accepted on 2026-12-09 after the plan review.

- **A1 Revert safety.** Copy each file before its first edit by a session. Back up by
  copying the affected files; never rely on `git stash create` (it skips untracked and
  ignored files). Never delete a file as "agent-created" without proof it did not exist.
- **A2 Baseline content.** The pre-edit copy is the baseline, so the user's own
  uncommitted work is not attributed to an agent.
- **A3 Baseline once.** Set it once per session. `SessionStart` also fires on resume,
  clear, compact and fork.
- **A4 Shim.** Use `curl -f --noproxy '*'`; stamp spooled events with a time; rename the
  spool file before replaying it.
- **A5 R10.** A group with only R10 flags is yellow.
- **A6 Needs you.** Only permission and input requests count. The idle notification
  (about 60 seconds after finishing) must not change a done session.
- **A7 Weights.** "Same session" is 2. Weights for the same pair of files add up; the
  merge threshold stays 3.
- **A8 Overlap data.** Record line ranges at each edit; `git diff` cannot attribute lines
  to sessions.
- **A9 AI review.** Run with `--settings '{"disableAllHooks": true}'` and no tools, and
  never send files flagged by R1 or R2.
- **A12 Validation.** Interview questions 1 to 5 before Phase 6; question 6 and the gate
  after Phase 7.
- **A13 Landing page honesty.** Say the app is in development; demo data must match what
  the rules would really produce.
- **A14 Email.** No backend; the download page uses a mailto link only.
- **A15 Spool files.** One file per event, `spool/<epoch>.<pid>.<random>.<agent>.event`,
  written under a `.tmp` name and then renamed, instead of one `spool/events.jsonl`.
  Concurrent appends of large events could interleave. Accepted with the Phase 1 plan.
- **A16 More Claude hooks.** Also register `PermissionRequest` (a permission dialog showed
  no `Notification` in testing) and `StopFailure` (fires instead of `Stop` on API errors).
- **A17 Green.** A group with no flags is green when its sessions are done, ended or stale.
- **A18 Failed commands.** No extra hook. The snapshot taken before a shell command is
  compared at "command finished" or, if that never comes, at the session's next edit,
  prompt, stop or end. A file an edit tool already reported meanwhile is not credited to
  the command. Accepted with the Phase 3 plan.
- **A19 File identity.** A file is its worktree plus its path. Events and touches store
  absolute paths; `repo_root` and the common git dir are kept on the session.
- **A20 No commits.** A repository with no commits is compared against the empty tree.
- **A21 Two worktrees.** The same file changed in two worktrees joins one group (weight 4)
  with a yellow note on each. Chosen by the owner.
- **A22 References.** A name counts when another file could really use it: top level or a
  member of a type, 3 or more letters, same language, not defined by the user itself.
  JavaScript with exports and Python also need an import of that module; a member must be
  called as `.name`, and in Swift its type named too. Tests offer no names to code.
- **A23 Overlap lines.** Each edit records only the lines it added and removed. A later
  session changing lines another wrote is red; after a shell command lines are unknown
  and the overlap is yellow.
- **A24 R10.** Money words count in file names and in added or removed lines. Chosen by
  the owner. Documentation and lockfiles count by name only.
- **A25 R9.** A large deletion is lines lost (removed minus added), so a rewrite is not
  one. The 40 percent test needs a file of 10 lines or more. Chosen by the owner.
- **A26 R4.** A publishing command that ran is critical; one refused or failed is a
  warning, "tried to run". Chosen by the owner.
- **A27 Rule details.** R2 wants the full `-----BEGIN ... PRIVATE KEY` header and never
  repeats what it found. R3 ignores renamed or moved tests. R8 skips documentation.
  A lockfile change is large from 100 lines. Rules are changed in `risk.json` in the
  app's support folder; fields left out keep their defaults.
- **A28 Review scope and menu bar.** The review shows sessions whose last event is within
  24 hours. Clear hides the sessions that are done, ended or stale at that moment; one
  returns with its next event, and nothing is deleted. The menu bar number counts groups
  whose sessions are all done, ended or stale; its dot is the worst colour of every shown
  group and of commands run by sessions that are in no group, and is absent when nothing
  has a colour. A file's diff opens in its own window, not in the panel. Chosen by the
  owner.
- **A29 Actions (Phase 7).** Overrides the PDF's `git stash create`: every revert first
  copies the affected files into `backups/<timestamp>/` in the support folder (private,
  with a manifest of path, existed, hash, mode and the hash after the revert). Review state
  is kept per file (unreviewed, approved, sent back, reverted); a group is approved when
  all its files are. Approval and sent back lapse when the file's diff hash changes (added
  and removed lines only) and the file shows "changed since". Approved groups leave the
  menu bar number and dot. Revert file puts back the copy kept before the first session's
  edit (this also removes other sessions' work on the file); an agent-created file is
  deleted only when the copy says it did not exist. Revert hunk is `git apply -R`, checked
  first with `--check`. Revert is refused while a session that changed the file is working
  or needs you, and when there is no before-copy. Each revert is confirmed in an alert that
  names the files, the backup folder and the restore commands. A failed revert leaves the
  tree as it was (a multi-file one is rolled back from the backup). Undo last revert
  restores byte for byte and refuses, naming the file, if the file changed since. Send back
  builds a prompt from ticked flags and a note, copies it, and marks the files sent back;
  Resume in Terminal runs `claude --resume <session id>` in the session's folder (Codex:
  clipboard only). The editor command defaults to `code -g {path}:{line}` and runs in a
  login shell. Chosen by the owner (no before-copy: refuse and explain).
- **A30 Codex (Phase 8).** Real payloads are in `Fixtures/codex` (captured from Codex
  0.166). `apply_patch` arrives as `tool_name: "apply_patch"` with the patch text in
  `tool_input.command`; the response is plain text. Files come from the `*** Add File`,
  `*** Update File`, `*** Delete File` and `*** Move to` headers (a rename lists both names;
  relative names are taken from `cwd`). A patch has no line numbers, so a Codex edit carries
  the "lines unknown" range and an overlap with it says "which lines is not known". `Bash`
  is a shell command, `PermissionRequest` is `needs_input`, `turn_id` is the turn id; the
  other Codex events (subagents, compaction, model calls) are ignored. `SessionStart` and
  `SessionEnd` carry no `turn_id`. Hooks come from `~/.codex/hooks.json` through
  `tools/install-codex-hooks.sh` (backup, preview, other tools' hooks kept, `--uninstall`);
  Codex skips them until trusted with `/hooks`, and Diffloom never bypasses that. Display
  names are "Claude Code" and "Codex". No real `PermissionRequest` was captured (the run
  needed no approval); its mapping follows the docs until one is. Chosen by the owner
  (real run for fixtures).
- **A31 AI review (Phase 9).** Optional and off by default (Preferences). Only the "Run AI
  review" button of one group sends anything: the group's name, each session's first prompt,
  the changed lines of its files (marked with the sessions that changed them) and the rule
  flags so far, to Anthropic through the user's own Claude Code login. Files flagged R1 or R2
  (found by Diffloom itself, whatever the caller or the settings say) and binary files are never
  sent; the prompt only counts them, and the app names them to the user. Each diff is cut at
  12,000 characters and the prompt at 60,000, with a visible note, and files past the limit are
  left out. It runs `claude -p --output-format json --tools "" --settings
  '{"disableAllHooks": true}' --no-session-persistence --disable-slash-commands
  --strict-mcp-config` from one empty folder of its own, prompt on stdin, 120 s limit (not
  `--bare`, which would skip the keychain login). The answer is a JSON array of `{severity,
  files, line, title, explanation, suggestedFix}`; it may sit in a code fence or have text
  around it; an item without a title is dropped and counted; nothing is guessed. Findings
  become flags with rule id `AI1`, never above `warning`, shown under their own heading, and
  they do not change a group's colour or the menu bar dot. Results are cached by a hash of the
  sent diffs plus the prompt version, and marked out of date when the diffs change. Chosen by
  the owner.
- **A32 Shippable (Phase 10).** The app installs hooks itself, so a DMG user needs no `jq`
  and no checkout: `HookEditor` (Core, pure) merges Diffloom's entries into
  `~/.claude/settings.json` and Codex's `hooks.json` with the same rules as `tools/install-*-hooks.sh`
  (keys and other tools' entries stay in their order; a parity test requires the same bytes). The
  preview is a unified diff; a backup `<file>.diffloom-backup-<time>` is written first; the file is
  replaced atomically; a file that is not a JSON object is refused. The shim is bundled in the app and
  copied to `~/.diffloom/bin/diffloom-hook`. First run (once, or "Set up again…"): git check (asks
  `xcode-select -p` so it never starts macOS's installer), per-agent preview and Install, a test event
  through the real shim (shown "Connected" only when the live listener, not the spool, heard it; the
  normalizer ignores it), and notification permission asked only on its button. Notifications: a
  group becoming ready and not approved, and a session entering "needs you", each once; the first
  board after launch only seeds; Do Not Disturb (Preferences, and the bell in the panel) drops
  banners without replaying them later. Robustness: database errors are logged (`os.Logger`, user
  data `.private`) and never stop capture; an unreadable database is renamed to
  `diffloom.sqlite.broken-<time>` and a new one starts; the listener restarts after 1, 2, 4 ... 30 s
  and removes the port file while down so the shim spools; the spool is also emptied every 5 s while
  running (the shim waits only one second); sessions silent for 30 days are deleted with their
  events, touches and before-copies, and the raw log keeps 30 days (revert backups are never pruned);
  a session whose folder was deleted drops out of the groups and is marked on its chip. Uninstall
  (Preferences) lists what it removes, asks once, removes only Diffloom's hook entries (with a backup of
  each file), the shim, and the support folder (including revert backups), then quits.
  `DIFFLOOM_HOME` points the app and the simulator at another home folder, for clean-room tests.
  `scripts/build-release.sh` archives with hardened runtime, Developer ID signs, notarizes with
  `notarytool`, staples and makes the DMG; `--adhoc` skips signing identity and notarization.
  The bundle id is `com.ashish.diffloom`.
- **A33 Main window (2026-12-11).** Besides the menu bar panel, one main window holds the app,
  styled after hearagent.app (look only, none of its features): a sidebar with Overview, Groups,
  Sessions, Risk rules, Activity and Settings, a ⌘K palette over pages, groups, sessions and
  actions, ⌘1 to ⌘5 and ⌘, for pages. Sessions is a read-only status board (Working, Needs you,
  Done; ended and stale sit in Done): nothing is dragged, edited or planned, so it is not the
  kanban board excluded from version 1. In the main window a file's diff shows inline next to its
  group; A28's own-window rule stays for the panel. Themes Classic and Indigo, each with a light and
  a dark side; the app is light by default, with Dark and Match system in Settings, Appearance
  (owner, 2026-12-11). The app has a Dock icon only while the main window is open. The
  Preferences, About, Sessions and Event log windows are folded into the main window. Usage and
  cost charts, voice, answering permission prompts and dev servers are out of scope. Chosen by
  the owner.

(A10 and A11 were process fixes: this file, and the phase rules in CLAUDE.md.)

## Open questions, to settle at the named phase
- Phase 7 and 9: GUI apps do not inherit the shell PATH; resolve `claude`, `code`, `git`.

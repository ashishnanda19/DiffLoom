# Progress

Order: W, 0, 1, 2, 3, 4, 5, simulator, 6, 7, 8, 9, 10.

| Phase | State |
| --- | --- |
| W: Landing page | Built 2026-12-09, revised after the owner's six reviews. Not deployed. |
| 0: Skeleton | Complete 2026-12-09. |
| 1: Capture real events | Complete 2026-12-09. |
| 2: Normalize events and track sessions | Complete 2026-12-09. |
| 3: Git layer | Complete 2026-12-09. |
| 4: Grouping and overlap detection | Complete 2026-12-09. |
| 5: Risk engine | Complete 2026-12-09. |
| Simulator | Complete 2026-12-09. |
| 6: Menu bar UI | Complete 2026-12-09. |
| 7: Actions | Complete 2026-12-09. |
| 8: Codex | Complete 2026-12-09. |
| 9: AI review | Complete 2026-12-09. |
| 10: Make it shippable | Built 2026-12-09. Notarization and the fresh-account install are yours to run. |

Code is on GitHub at `ashishnanda19/DiffLoom` (private). For Vercel, set the root
directory to `web`.

## Phase W: Landing page

Built in `web/` (Next.js 16, React 19, TypeScript, Tailwind CSS 4). The thirteen
sections, `/download`, `/privacy`, `/terms`, a 404, sitemap, robots, social image.
Design record: `DESIGN.md`. How to run: `web/README.md`.

### Check results

- Lint, type check and build pass.
- Playwright tests: 32 passed, 0 failed.
- Screenshots at 375, 768 and 1440: `web/screenshots/` (not committed;
  `npm run screenshots` rebuilds them). No horizontal overflow (tests also cover 320).
- Lighthouse, performance / accessibility / best practices / SEO:

| Page | Mobile | Desktop |
| --- | --- | --- |
| `/` | 93 / 100 / 100 / 100 | 100 / 100 / 100 / 100 |
| `/download` | 98 / 100 / 100 / 100 | 100 / 100 / 100 / 100 |

The first Lighthouse run scored 64 for mobile performance on `/` (3,330 ms of blocking
time). Later runs, including 7 cold ones, scored 93 or more. Treated as a one-off.

### Changes from the owner's first review

- Headline is "Your agents wrote it." No fixed number of agents anywhere.
- Claude and Codex marks beside their names, with a trademark note in the footer.
- The blurred, still hero picture is now a sharp five-step walkthrough with Pause and
  step buttons (`web/components/mockups/hero/`).
- Announcement and build line read "Early access is on the way" and "First build coming soon".

### Changes from the owner's second review

- Navigation rebuilt as a floating glass bar with a sliding highlight, progress line and
  phone menu. "Tour" is now "Review window" (`/#review`).
- Feature, problem, setup and privacy pictures animate to show what happens. The review
  tabs turn by themselves until touched.
- Closing box rebuilt: agent threads weaving into the mark, headline strike-through.
- Added a hero backdrop, a ticker of the planned risk rules, section reveals and a large
  footer wordmark.
- One "Pause animations" switch; reduced motion removes all animation.

### Changes from the owner's third review

- New logo, supplied by the owner, redrawn as vectors: nav, footer, product pictures,
  favicon, sharing image. The hero's menu bar uses the black silhouette.
- Download button rebuilt (`web/app/button.css`).
- Closing box is now light, matching the page.

### Changes from the owner's fourth review

- Footer rebuilt in the style of a reference the owner chose, with its own copy and artwork.
- Download button is a flat indigo pill.

### Changes from the owner's fifth review

- New logo (mark and lettering), replacing the cloud everywhere.
- Codex is shown like Claude Code: every "Soon" label is gone.
- No dots before section headings or in the announcement.
- The scrolling rule ticker is now a two-column risk rules panel.

### Changes from the owner's sixth review

- Closing section and footer use the page's own background, not navy.
- The trademark and non-affiliation paragraph is removed from the footer.
- The "Review window" navigation link is now "Review".

For the app phases: use `web/public/brand/diffloom-icon.svg` for the app icon and
`diffloom-mono.svg` as the menu bar template image.

### Departures from the plan

- Tour heading is "A review window / for the whole change." The plan's second line
  matched a reference site word for word.
- The site says the app is not built yet (Codex aside, below): new announcement text, "First build coming
  soon", the comparison column marked "In development", the demo
  files really overlap, and the negative-total finding is tagged "Optional AI review".
- `/download` stores nothing; the email field opens the visitor's mail app.
- Copy the plan did not give (card sentences, captions, FAQ answers, footer line) is new.
- `next.config.ts` stops `next dev` writing agent instruction files into the repo.
- Phones get a menu button; the plan had only logo and Download there.
- The risk rules panel is not one of the plan's sections.

### Open before launch

- Codex support is built (Phase 8), so the site's claim holds for edits and commands.
  One Codex event, the permission request, has no real capture yet (see Phase 8 gaps).
- Domain: set `url` in `web/lib/site.config.ts`.
- Check Anthropic's, OpenAI's and Apple's brand guidelines for the marks. The footer no
  longer says they are trademarks or that Diffloom is unaffiliated (owner's request).
- Privacy and terms are drafts and need legal review.
- "Your code never leaves your Mac." is absolute, but the optional AI review sends a diff.
- Tested in Chromium only, with no physical phone. Motion was judged from captured frames.
- No independent design or motion review was run.
- The mail app opening was not verified.

## Phase 0: Skeleton

Core package (`Packages/DiffloomCore`, GRDB 7.12.1), `project.yml`, the menu bar app
(`App/`) and `tools/sim/make-sandbox.sh`, which creates `sandbox-shop/`.

### Checks

Run on 2026-12-09 with Xcode 27.2.

| Check | Result |
| --- | --- |
| `swift test` | 2 tests passed, 0 failed |
| Sandbox, `node --test` | 2 passed, 0 failed |
| `xcodegen generate` | Passes |
| `xcodebuild -scheme Diffloom -destination 'platform=macOS' build` | Succeeds |
| Built app | `LSUIElement` true, macOS 14.0, signed to run locally, template menu bar image |
| Launch | Running as an accessory app (no Dock icon), no crash report |
| Icon in the menu bar | Seen by the owner, popover reads "Diffloom is running" |

Before Xcode was installed, `swift test` failed on the Command Line Tools alone
(`TestingMacros` plugin not found). It needs Xcode.

### Known gaps

- Nothing stops two copies of the app running (Xcode's Run beside an opened build). It
  matters from Phase 1, when each copy would write the listener's port and token.
- The bundle id was the plan's placeholder `com.example.diffloom`; it is now `com.ashish.diffloom`.
- Opening the app from Spotlight or Finder shows nothing: it lives only in the menu bar.

### Try it

```sh
tools/sim/make-sandbox.sh
cd Packages/DiffloomCore && swift test && cd ../..
xcodegen generate
xcodebuild -scheme Diffloom -destination 'platform=macOS' -derivedDataPath DerivedData build
open DerivedData/Build/Products/Debug/Diffloom.app
```

## Phase 1: Capture real events

Shim (`scripts/diffloom-hook`), installer (`tools/install-claude-hooks.sh`), capture code
in Core (`Events/`, `Store/`), and in the app a loopback listener and the Event log
window. Only one copy of the app can run.

### Checks (2026-12-09)

| Check | Result |
| --- | --- |
| `swift test` | 23 tests passed, 0 failed |
| `xcodebuild` | Succeeds |
| Shim to running app (made-up messages) | Logged, also at 3 MB; wrong token gets 403 |
| App closed | Shim exits 0 in 0.03 s, event replayed on next launch |
| Second copy | Quits, first keeps listening |
| Installer on a copy of the real settings | Only adds lines; uninstall restores it byte for byte |
| Real Claude Code sessions, Event log | The owner saw all seven event types arrive |
| Fixtures | 10 payloads from the sandbox sessions, names and prompt text replaced |

### Known gaps

- **No permission-prompt sample.** The only `Notification` captured is `idle_prompt`,
  about 60 s after finishing (see amendment A6). Phase 2 needs a real one, or the
  `PermissionRequest` hook, for "needs you".
- `events-raw.jsonl` grows without limit until Phase 2 adds the database.
- A 3 MB event took 0.5 s of the shim's 1 s. A much larger one could time out and be
  recorded twice. Not tested.
- Events the app fails to answer in time are replayed only at the next launch.

## Phase 2: Normalize events and track sessions

Claude normalizer, session tracker and SQLite database in Core; a Sessions window in the
app, with the raw log under Debug. Nine hooks (SPEC A16).

### Checks (2026-12-09)

| Check | Result |
| --- | --- |
| `swift test` | 38 tests passed, 0 failed |
| `xcodebuild` | Succeeds |
| Fixtures | 14, four new from a permission-and-new-file sandbox session |
| Live events | A running session appears in the database as `working` |
| Two sessions in two terminals | Both tracked; the owner saw "needs you" turn orange, and rows reach done |

### Known gaps

- "Needs you" clears when the approved tool finishes; nothing reports the approval itself.
- A failed tool sends `PostToolUseFailure`, not `PostToolUse`. It is not registered, so a
  failed shell command that changed files has no "after" event. Decide in Phase 3.
- Pressing Escape sends no `Stop`; the session shows working until it goes stale.
- Sessions from before this build are not listed.
- `StopFailure` has no fixture, and `NotebookEdit` is treated as "other".

## Phase 3: Git layer

Git runner, repository lookup, change recorder, diff service and diff parser in Core
(`Git/`); database version 2; Debug menu "Changes of selected session" (SPEC A18 to A20).

Git is only read: no index refresh, and repository hooks, file watchers, external diff
tools and text converters are off. The database now holds copies of files agents change,
readable only by this user.

### Checks (2026-12-09)

| Check | Result |
| --- | --- |
| `swift test` | 68 tests passed, 0 failed |
| `xcodegen generate`, `xcodebuild` | Pass |
| Live database | Upgraded to version 2 with the earlier sessions kept |
| Real session in `sandbox-shop` | Debug window listed only `coupon.js` (Edit, just the new line) and `phase3.js` (Bash, added); the earlier uncommitted work did not appear |

### Known gaps

- A diff compares the "before" copy with the file as it is now, so later edits by you or
  another session show in it.
- Anything that changes a file while a command runs (you, a formatter, a watcher) is
  credited to the command. For a failed or refused command that lasts until the session's
  next edit, prompt or stop.
- Shell changes are missed for ignored files, files outside the session's repository,
  folders without git, files a command both changes and commits, and branch switches or
  pulls that leave files unmodified.
- All git work for one event shares 0.7 s. In a very large repository a snapshot can be
  skipped, with no warning.
- Snapshots of a running command are in memory: restarting the app loses them, and events
  replayed from the spool carry no shell changes.
- Over 1 MB, a file is compared with the commit or listed with no lines. At most 200
  already-modified files are copied per command.
- A rename shows as a deletion and an addition.
- macOS asks before the app reads a project in Desktop, Documents or Downloads, and a
  rebuilt app may be asked again until it is signed (Phase 10). If refused, changes stay
  empty and the app does not say why.
- Stored copies are never removed.
- Sessions from before this build list no changes.
- The Changes window does not follow the selection: press Refresh.

### Try it

```sh
cd ~/Desktop/DiffLoom
xcodegen generate
xcodebuild -scheme Diffloom -destination 'platform=macOS' -derivedDataPath DerivedData build
open DerivedData/Build/Products/Debug/Diffloom.app
```

Run a Claude Code session in `sandbox-shop`, click its row in Sessions, then Debug,
"Changes of selected session".

## Phase 4: Grouping and overlap detection

Pure grouping in Core (`Grouping/`): symbol finder, six kinds of link, union-find
grouper and overlap detector; `Git/ReviewLoader.swift` reads its input. Edits now record
exact changed lines, and the prompt behind each (database version 3). No UI (SPEC A21
to A23).

### Checks (2026-12-09)

| Check | Result |
| --- | --- |
| `swift test` | 107 tests passed, 0 failed |
| `xcodegen generate`, `xcodebuild` | Pass |
| Golden coupon | Real hook payloads, three sessions: one group, "checkout.js references applyCoupon from coupon.js" |
| This repository's own commits | Used to remove false links from common property names and test files |
| Real `sandbox-shop` sessions (copy of the database) | One group for `coupon.js`, `coupon.test.js`, `phase3.js` with a yellow overlap |

### Known gaps

- **Which sessions make up a review is not decided.** Every session with changes is
  grouped, so an old one can lend a group its label. Settle in Phase 6.
- References are found with regular expressions and indentation. Missed: a Swift member
  used where its type is never named, a name re-exported through an index file under a
  different folder, minified or badly indented code. Only JavaScript, TypeScript, Python
  and Swift link this way.
- Your own edits between two agents' edits are not followed, so line comparison can be off.
- "Undid" is only reported when the later edit's old text contains the earlier new text.
- Older records have wide line ranges, so their overlaps stay yellow.
- Grouping 200 files takes about 0.6 s in a debug build.

### Try it

```sh
cd ~/Desktop/DiffLoom/Packages/DiffloomCore
swift test --filter "CouponTests|EdgeTests|OverlapTests|GrouperTests"
```

## Phase 5: Risk engine

Rules R1 to R10, their settings and the group colour in Core (`Risk/`), plus reading a
session's shell commands from its events. No UI (SPEC A24 to A27).

### Checks (2026-12-09)

| Check | Result |
| --- | --- |
| `swift test` | 128 tests passed, 0 failed |
| `xcodegen generate`, `xcodebuild` | Pass |
| Golden coupon | R10 on `checkout.js` and `coupon.js`; the group is yellow |
| This repository's own commits | Removed two false alarms (a placeholder file "deleted", documents that mention a key header) |
| This conversation's commands | The three that pushed are flagged; text that only mentions a push is not |
| Real `sandbox-shop` sessions (copy of the database) | Yellow: R10 on `coupon.js` and `coupon.test.js`, one overlap |

### Known gaps

- R10 is broad: a project about shopping will often be yellow.
- R4 misses a push hidden in a script, an alias, `xargs` or `timeout`, and an agent's
  `rm -rf` run as a command (R8 reads files only).
- R4 cannot tell a refused command from a failed one.
- R2 knows three kinds of secret. Passwords and other providers' keys pass.
- Rules read the diff: binary files and files too large to copy get path rules only.
- A push by a session that changed no files is in no group; Phase 6 shows it on the session.
- Nothing reads `risk.json` in the app yet; Phase 6 does.

### Try it

```sh
cd ~/Desktop/DiffLoom/Packages/DiffloomCore
swift test --filter "RiskRuleTests|CommandRuleTests|GroupRiskTests|CouponTests"
```

## Simulator: fake agent scenarios

`tools/sim/run-scenario.sh <name>` resets `sandbox-shop`, changes files like a scripted set
of agents, sends the matching events to the running app through the real hook shim, then
compares what the app recorded with `tools/sim/scenarios/<name>.expected.json`. Events are
built from the captured fixtures; only values of existing fields are replaced. The player
is the `DiffloomSim` target. The app does not include it.

### Checks (2026-12-09)

| Check | Result |
| --- | --- |
| `swift test` | 136 tests passed, 0 failed |
| `xcodegen generate`, `xcodebuild` | Pass |
| Five scenarios against the running app | All PASS; `coupon` run again on the final build |
| Without confirmation | Refuses to discard sandbox changes |

| Scenario | Result |
| --- | --- |
| coupon | Yellow: one group, three sessions, R10 |
| overlap | Red: same lines in `checkout.js` |
| risky | Red: R1, R3, R4 (plus R10) |
| single | One group, one session |
| stuck | In progress; stale after 15 minutes |

### Known gaps

- No scenario command is run. The `git push` in `risky` is only an event.
- `stuck` turns stale in the app only after 15 real minutes; tests pass the time in.
- Each run uses new session ids, so simulated sessions pile up in the app's list.
- A run that discards changes first copies the sandbox to `sandbox-shop-backups/`. Nothing
  removes old copies.

### Try it

The app must be running. The command asks before discarding sandbox changes.

```sh
cd ~/Desktop/DiffLoom
tools/sim/run-scenario.sh coupon    # also: overlap, risky, single, stuck
```

## Phase 6: Menu bar UI

The panel, the group view, the diff window and preferences, over new Core pieces in
`Review/` (scope, board, group detail, diff rows, loader). Views only draw (SPEC A28).

### Checks (2026-12-09)

| Check | Result |
| --- | --- |
| `swift test` | 176 tests passed, 0 failed |
| `xcodegen generate`, `xcodebuild` | Pass |
| Five scenarios against the rebuilt, running app | All PASS |
| The running app's own board (from its log) | After Clear and `coupon`: 3 groups, 1 ready; the coupon group is yellow with three sessions. The dot was red because this repository's own group, from the real Claude Code session building Diffloom, holds a `git push` |
| Views drawn offscreen, light and dark | Panel, group, diff (added, removed, flagged line, binary), menu bar icon with each dot |
| Menu bar, panel and diff window on your screen | Yours to confirm (below) |

### What changed under the hood

- Rebuilding was 6 seconds with 31 sessions and about 90 files. Diffs are now kept while a
  file keeps its size and modified time (`DiffCache`): the first rebuild after launch still
  takes about 6 seconds, later ones about 1 second, all off the main thread.
- Two bugs found by looking at the drawn views: text selection on the whole diff doubled
  its row height, and two lists in one scroll view shared ids, which hid the first diff row.
- `ReviewFile` knows whether a file is binary; the database stores the Clear time (v4).
- The Sessions window moved under Debug; the panel has the session chips.

### Known gaps

- **Press Clear before checking**, or earlier simulator runs from today join the group.
- Work thrown away by hand (reset, checkout) can linger until Clear.
- A cleared session that acts again returns with all of its changes.
- This Claude Code session is real work, so it appears as its own group (red while it holds
  a `git push`).
- A rebuild takes about 1 second here (a debug build, 90 files); release builds are faster.
- Launch at login from a development build points at the build folder; I did not switch
  it on.
- Resolves two earlier gaps: a push by a session with no files shows on its chip; the app
  now reads `risk.json`.
- The debug windows stay under the Debug menu; Phase 10 removes them.
- Views without a live check: Preferences, keyboard use and VoiceOver.

### Try it (2 minutes)

```sh
cd ~/Desktop/DiffLoom
tools/sim/run-scenario.sh coupon
```

1. Click the menu bar icon and press **Clear**.
2. Run the command above (answer `y` when it asks about the sandbox).
3. The menu bar shows a number and a dot; the panel lists the coupon group, yellow, with
   three session chips.
4. Open it: "Why these files are grouped", the flags, and the files under each session.
5. Click `coupon.js`: the diff window opens with green lines and the rule note.

## Phase 7: Actions

Approve, revert safely, send work back, open in the editor. Rules: SPEC A29.

### Built

- Core `Actions/`: `ReviewState` (+ diff hash, derived group state), `BackupStore`,
  `HunkPatch`, `Revert` (pure plan), `Reverter` (backup, apply, roll back, undo),
  `ReviewActions` (facade), `SendBack` and `ResumeScript`, `EditorCommand`, `Shell`;
  `Store/AtomicFile`, `SessionDatabase+Review` (table `review_state`, migration v5).
- App: approve and revert buttons, state tags, an alert helper, the Send back window,
  Undo last revert in the panel footer, the editor command in Preferences,
  the Terminal automation text in `project.yml`.

### Checks

- `swift test`: 223 tests in 43 suites pass.
- `xcodegen generate` and `xcodebuild`: build succeeds.
- Done when: `ScenarioRevertTests` plays `coupon` into a temporary sandbox, reverts a hunk
  of `checkout.js`, and undoes it byte for byte; created, deleted, binary and modified
  files are tested the same way.
- All five simulator scenarios still PASS against the rebuilt live app.
- Offscreen renders checked: group view with states, diff actions, Send back window.

### Known gaps

- Whole-file revert also removes other sessions' work on that file.
- No before-copy (over 1 MB, or a shell-made change): Revert refuses.
- Backups are kept; nothing cleans them until Phase 10.
- Resume in Terminal needs the macOS Automation permission and `claude` on Terminal's PATH.
- The editor command runs in a login shell, from your own setting.
- Alert dialogs and button clicks were not clicked by me.
- A development build is ad-hoc signed, so macOS asks for Desktop folder access again
  after each rebuild; until you answer, the app cannot read files or take hooks.

### Try it (2 minutes)

1. Click the menu bar icon and press **Clear**; run `tools/sim/run-scenario.sh coupon`.
2. Open the coupon group, click `coupon.js`, press **Revert hunk…** and confirm.
3. Look at `sandbox-shop/coupon.js`: it changed.
4. Press **Undo last revert…** in the panel footer: the file is back, byte for byte.

## Phase 8: Codex

Codex sessions work like Claude Code sessions, alone or mixed. Rules: SPEC A30.

### Built

- `tools/install-codex-hooks.sh`: merges into `~/.codex/hooks.json` (your other hooks stay),
  backup, preview, asks first, idempotent, `--uninstall`, tells you to trust with `/hooks`,
  warns if `config.toml` has `hooks = false`.
- Real payloads from a Codex run in `Fixtures/codex/` (8 events, including `apply_patch`).
- Core: `Normalizer.codex` and `Normalizer.normalize`, `ApplyPatch` parser, `Agent.title`,
  `LineRange.unknown`; the recorder and database use `normalize`.
- Simulator: `agents` per scenario, Codex payloads from the fixtures, a `mixed` scenario.
- App: agent names on session chips, file rows, flag lines and the diff header.

### Checks

- `swift test`: 243 tests in 47 suites pass; `xcodegen generate` and `xcodebuild` succeed.
- Done when: the golden test `CodexMixedTests` puts one Claude session and one Codex session
  in one group, with the overlapping file flagged. The `mixed` scenario does the same live,
  through the real shim, against the rebuilt app (all six scenarios PASS).
- A real Codex run (CLI 0.166, trusted hooks) sent events to the running app; the fixtures
  are those events with the username replaced.
- Revert and undo are tested on a Codex-added file and a Codex rename, byte for byte.
- Offscreen renders checked: group view, diff header, with both agent names.

### Known gaps

- **No real `PermissionRequest` capture.** Codex wrote outside the project without asking,
  so the permission mapping follows the docs; its test says so.
- A Codex patch has no line numbers: overlaps with it say the lines are not known, so a
  Codex and a Claude edit to the same lines are reported as "same file", not "same lines".
- Codex has no resume: Send back copies the prompt only.
- The real run used the Codex CLI bundled in the ChatGPT app (its path moves when that app
  updates); I did not test the desktop app's own sessions.
- A development build asks for Desktop folder access again after each rebuild.

### Try it (2 minutes)

1. Press **Clear** in the panel. In one terminal run Claude Code in `sandbox-shop`, in
   another run Codex there (`/Applications/ChatGPT.app/Contents/Resources/codex-cli/bin/codex`).
2. Ask each to change `coupon.js` / `checkout.js`.
3. The panel shows one group; the session section names "Claude Code" and "Codex"; the diff
   header names who changed the file. Or, without agents: `tools/sim/run-scenario.sh mixed`.

## Phase 9: AI review

Optional, off by default. Rules: SPEC A31.

### Built

- Core `AIReview/`: `ReviewPromptBuilder` (pure; leaves out R1/R2 and binary files, caps
  sizes, hashes the diffs), `AIFindings` (defensive parser, severity capped at warning),
  `AIReviewer` with an `AIRunning` runner and a cache, `ClaudeRunner` (headless `claude`,
  no tools, hooks off, stdin, timeout). Database migration v6 adds `ai_review`.
- App: a toggle and the plain "what leaves your Mac" text in Preferences, a "Run AI review"
  button and spinner per group, an "AI suggestions: verify yourself" section with
  explanation, suggested fix, open-in-editor, what was not sent, and an out-of-date note.

### Checks

- `swift test`: 274 tests in 53 suites pass (no network); `xcodegen generate` and
  `xcodebuild` succeed; all six simulator scenarios PASS on the rebuilt app.
- Done when: `DIFFLOOM_LIVE_AI=1 swift test --filter AILiveTests` sent the coupon group to
  the real `claude` twice, and both times the first finding was the bug: "Fixed coupon can
  make total negative" (`WELCOME5` is 500 cents, `checkout` subtracts it unchecked), with a
  fix and `checkout.js` line 9. The first prompt worked; it was not changed. About 11 seconds
  per run.
- The run does not report itself: no Diffloom event came from its folder, so hooks stay off.
- Offscreen renders checked: button, spinner, results, out-of-date, error, Preferences.

### Known gaps

- An AI answer can be wrong or incomplete. It also pointed out other things (a non-string
  coupon code, a duplicated cart total); only the negative total is the planted-style bug.
- Claude Code keeps one empty record for the review's working folder in `~/.claude/projects`
  (`...diffloom-ai-review`); it is reused, never one per review.
- It uses the Claude model your login defaults to, and a few cents of your usage per run.
- No progress detail while it works (up to two minutes) and no cancel button yet.
- The button and results were not clicked by me in the real app: only the render and the
  same code path through the live test.

### Try it (2 minutes)

1. Preferences, switch on "Offer Run AI review on each group".
2. Press **Clear**, run `tools/sim/run-scenario.sh coupon`.
3. Open the coupon group and press **Run AI review**. After about 10 to 20 seconds the
   "AI suggestions" section lists the negative-total problem first. Press it again: the
   saved result appears at once.

## Phase 10: Make it shippable

Rules: SPEC A32.

### Built

- Core `Setup/`: `HookEditor` (ordered-JSON merge, unified-diff preview), `HookInstaller`
  (backup, atomic write, shim copy), `Toolchain` (git check), `ConnectionTest`, `Uninstaller`.
  `Notify/NotificationPlanner` (pure). `Store/`: `Retention` (30 days), `Backoff`,
  `SessionDatabase.openOrRecover`. `Review/FolderCheck`; a deleted folder is skipped by the
  loader and marked on its chip.
- App: Welcome window (four steps), About window, Notifier (banners, Do Not Disturb bell in the
  panel and in Preferences), Uninstall with a confirmation that lists everything, listener restart,
  periodic spool drain, pruning at launch and daily, logged non-fatal errors.
- `scripts/build-release.sh [--adhoc]`, `Diffloom.entitlements`, hardened runtime for Release,
  the shim bundled in the app, `DIFFLOOM_HOME` for clean-room runs. The existing app icon is used.

### Checks

- `swift test`: all pass (see the report); `xcodegen generate` and `xcodebuild` succeed.
- Clean room (empty home with a fake `~/.claude/settings.json`): the Welcome window opened by
  itself; Install wrote the hooks beside the other tool's, with a backup; the test event showed
  **Connected**; `coupon` and the five other scenarios PASS against it.
- `scripts/build-release.sh --adhoc` built the Release archive (hardened runtime, apple-events
  entitlement, shim inside), a DMG that mounts with an Applications link; the app copied out of the
  DMG started in an empty home, showed Welcome, and passed `coupon`.
- The listener was made to fail: the port file went away, a new port appeared 1 s later, and the
  next event arrived live. A late spool file was picked up within 5 s while the app ran.

### Known gaps

- **Not notarized.** This Mac has no Developer ID certificate, so signing with one, `notarytool`
  and `stapler` are written but never run. The "fresh macOS account installs the DMG" check is
  yours: it needs the paid Apple Developer Program ($99 a year) (the bundle id is now
  `com.ashish.diffloom`).
- Banners were not seen on screen: macOS asks permission once and I cannot press Allow. The
  decisions are unit-tested; the banner call is the standard one. Clicking a banner marks its group
  open for the next time you click the menu bar icon (a menu bar app cannot be opened from code).
- Pressing the Welcome, Preferences and Uninstall buttons was not done by hand (no accessibility
  permission here): the same model methods ran in a DEBUG-only automatic run, and the alert text
  was captured without confirming it.
- A development build asks for Desktop folder access after each rebuild; while that question is
  open, capture waits and the shim spools (events are kept and arrive after you answer).
- Pruning never deletes revert backups; only Uninstall does.

### Try it (2 minutes)

1. Quit Diffloom and open the new build. The Welcome window appears (or Preferences, "Set up again…").
2. Show the exact change for Claude Code, Install, Send test event: "Connected".
3. Run `tools/sim/run-scenario.sh coupon --yes`; the group appears. Click the bell in the panel for
   Do Not Disturb. To try the DMG: `scripts/build-release.sh --adhoc`.

## Early-access release (2026-12-09)

- Bundle id changed to `com.ashish.diffloom` (project.yml, Logger subsystems, queue labels).
- `scripts/build-release.sh --adhoc` DMG (not notarized) published as v0.1.0 on the repo's own Releases page
  (`ashishnanda19/DiffLoom`, made public 2026-12-09). There is one repo only; the short-lived
  `diffloom-releases` repo is not used.
- Users approve the first launch with System Settings, Privacy & Security, Open Anyway. The note
  is in the README, on /download and in the FAQ. Remove all three once the app is notarized.
- `web/lib/site.config.ts` `downloadUrl` points at the release asset.
- Privacy and Terms pages rewritten against the code (2026-12-09): the AI review list now includes
  the first 400 characters of each session's prompt, file names, agent names and flags; added what is
  stored and for how long (30 days, backups until uninstall), the agents' own providers, GitHub
  downloads, and a full list of what the app can change. Still marked "Draft. Needs legal review."

## Website polish pass (2026-12-09)
- New: proof band with count-up stats and a rule belt, section connector threads, hero entrance,
  risk-panel scan line, How it works node and stub animation, privacy wire end nodes, closing
  section threads and glow, primary button glint. CSS in `web/app/polish.css`; rules data moved to
  `web/lib/rules.ts`.
- Checks: lint, typecheck, build clean; Playwright 34 passed, 1 skipped.
- Not done: the motion-reviewer subagent pass from the design skill (not requested), and no commit.

## Website interaction pass (2026-12-09)
- Added `ScrollFx`, `Words`, `FloatChips`, `Ambient` and `web/app/interact.css`: hover rings and pointer light on cards, pricing tilt, scroll-linked rise on the big panels, parallax light, word-by-word headings, cursor glow, floating labels, closing-mark rings, animated FAQ.
- No new dependencies. Lint, typecheck, build clean; Playwright 34 passed, 1 skipped. Not committed.

## Website tidy (2026-12-09)
- Removed the floating corner labels and the stats band with the rule belt (and `CountUp`); removed the thread into the closing logo and its rings. Enriched existing animations instead (see DESIGN.md "Interaction layer"). Lint clean; Playwright 33 passed, 1 skipped. Not committed.

## Mac app UI tidy (2026-12-09)
- Panel: slide between the list and a group, quiet icon footer (Preferences, Do Not Disturb, More), a line under each group saying what is flagged, session chips show what each session was asked. Hover and approve feedback; working sessions get a slow ring (still with Reduce Motion).
- Group and diff: status says Critical, Warning or Clear; flags are one line each with file:line; reasons start collapsed so the files come first; diff header shows +/- counts. Internal rule IDs are no longer shown (kept in a tooltip).
- Removed from the shipped UI: "Test: restart the listener", the "Changes" debug window, the agent name repeated on every file row, and long explanatory text in Welcome, About, Preferences and Send back.
- Checks: xcodebuild succeeds, swift test 314 passed. Looked at dark-mode captures of the panel, group, diff, send back, preferences, welcome and about. The animations themselves were not watched live, and light mode was not re-captured reliably.

## Production-scale test (2026-12-10)
- New sandbox `sandbox-acme/` (an online store's API, 30 files: server, services, migrations, tests, CI, Docker, Terraform, docs), made by `tools/sim/make-prod-sandbox.sh` from `tools/sim/acme-template/`. A scenario picks its sandbox with `"sandbox": "acme"`; its first commit is "Initial acme". `diffloom-sim` and `Sandbox(firstCommit:)` take the name from the scenario; `sandbox-shop` stays the default.
- New scenario `prod`: 10 sessions (7 Claude Code, 3 Codex): colliding coupon edits, a Stripe upgrade, a migration with a destructive statement, CI and Docker changes with a skipped test, a leaked `sk-` key in `.env`, a big rewrite, a docs-only session, and a push, publish and `terraform apply` left unfinished. Run against the live app it gives 7 groups and matches `prod.expected.json`; it also runs offline in `swift test` (315 passed).
- What it showed: grouping, overlaps (including "one session undid another's change"), session states and every risk rule behaved correctly at this size. No Core bug found.
- Fixed in the app: a group with many flags pushed the files off screen. The group view now shows four flags and "Show N more". The session chip row fades at the right edge so it reads as scrollable.
- Debug screenshot helper: `DIFFLOOM_GROUP=N` opens the Nth group and waits for the board to settle; `DIFFLOOM_DIFF` also matches a full path.
- Noted, not changed: R8 (destructive patterns) only reads file contents, so `psql -c "DROP TABLE ..."` run as a command is not flagged (the SQL file was). Unrelated changes are bundled in "Other changes" by design, so one session's push can sit with another's small edit. Both are product decisions.
- Not committed.

## Destructive commands and real-agent test (2026-12-10)
- R8 now also flags a destructive command an agent ran (`rm -rf`, `psql -c "DROP TABLE ..."`, `chmod 777`, curl piped into sh), as a warning ("Ran a destructive command", or "Tried a destructive command" when refused). Text that is only printed or searched for (`echo "rm -rf x"`, `git commit -m "drop table"`, `grep`) is not flagged. Code: `CommandRule`. Tests: `CommandRuleTests`.
- Real Claude Code sessions (haiku, headless, project-level hooks into the Debug app) in a copy of the acme sandbox: three at once on overlapping files, then one that changed files only through Bash (git mv, rm, echo >, rm -rf, git push). Groups, the "2 sessions changed X in different places" note, the Bash-made adds, deletes and renames, R4 and the new R8 all came out right.
- Bug found and fixed: when a session that started later edited a file before an earlier-started session did, the diff was taken from the earlier-started session's "before" copy, which already held the other's change. That change was missing from the diff and from Revert. `ReviewLoader` now takes the diff from the session that touched the file first. Regression test: `DiffCacheTests` "a session that starts later but edits first...".
- Noted, not changed: a group's label is the first 60 characters of the first prompt, so a long prompt shows cut mid-word (spec rule, tested). Codex was not run (not installed here); its path is covered only by fixtures and the simulator. A failed `git push` is still reported as "Ran git push" (critical).
- Checks: swift test 318 passed, xcodebuild succeeds. Not committed.

## X profile, About window, section seams (2026-12-11)
- X account @ashish19n added to the website footer and to the About window (links to X and GitHub).
- Website: `web/app/bands.css` gives every second section a tinted wash with feathered top and bottom edges, so sections melt into each other. In Chromium and Safari the wash and the section also fade in with scroll (CSS scroll-driven animation); other browsers and reduced motion see the finished style. Lint, typecheck, build and 33 Playwright tests pass; macOS app builds.
- Section dissolve made script-driven so it works in every browser: `ScrollFx` writes `--in`/`--out` on each `main > section`; `bands.css` turns them into opacity (a section fades up from a haze as it rises, thins out as it leaves) and fades its wash with it. Reduced motion and no-script keep the finished style. Lint, typecheck, build, 33 tests pass.
- Section dissolve strengthened: each section now arrives with up to 16px blur and low opacity and sharpens over about two-thirds of a screen of scrolling (`--in` range widened). Checked in a mid-transition screenshot.
- Section dissolve extended to the other pages: `[data-seam]` marks blocks that blur in as they scroll (privacy and terms sections, the download page's instruction blocks); the download card and 404 page enter with the hero entrance. `ScrollFx` now re-runs on route change. Blocks visible on arrival stay sharp. Lint, typecheck, build, 33 tests pass.

## Lavender ground, pixel robot, pixel sky (2026-12-11)
- Page background is one soft lilac, `#f1edff` (was `#f5f6fa`); the share image matches.
- Bit, a pixel-art robot (`web/components/mascot/PixelBot.tsx`): eyes follow the pointer, it blinks
  and bobs; on hover or tap it smiles, blushes, waves, shows hearts and says a line. Placed beside the
  hero headline, the pricing card and the FAQ on wide screens.
- `PixelSky`: fixed drifting, twinkling pixel sparks in the side gutters on every page.
- All of it stops for reduced motion and the pause switch. Lint, typecheck, build, 33 Playwright tests pass.

## Section colours and Bit the token robot (2026-12-11)
- Every home section has its own pastel ground and vivid glow colour (`web/app/bands.css`), feathered
  so they blend; section labels take the colour; buttons wobble on hover; labels pop in.
- The robot is now Bit, a round pixel token (`TokenBot.tsx`) driven by `BitGuide.tsx`: one Bit for
  the whole site, on phones too. It flies from the hero to the bottom-left corner as you scroll,
  changes colour per section, says a line about each section, smiles and waves on hover, flips like
  a coin with confetti on tap. `PixelBot.tsx` removed.
- Lint, typecheck, build, 33 Playwright tests pass; checked at 1440 and 390 wide, no console errors.
- Section colours made more vivid and alternating warm/cool (pink, aqua, tangerine, sky, lemon, grape, lime, coral, cyan) with a shorter feather, so neighbours contrast instead of merging. A solid-colour trial was tried and reverted at the owner's request. Bit made about 15% smaller.
- Cards adapt to their section (`web/app/embed.css`): surface, panel, line, tint and shadow tokens are mixed from the section colour, so every card looks set into its background; the pricing header follows the section too.

## Spark bot, curated palette, sign-off (2026-12-11)
- Bit redrawn as an original spark bot: clay-orange face in a halo of eight twinkling pixel rays
  (evokes a friendly coding assistant without copying any company's logo).
- Section palette rewritten in OKLCH with matched lightness and chroma (violet, rose, lagoon,
  apricot, cobalt, butter, orchid, mint, coral, sky); fine film grain over the page.
- Footer ends with "Made with ♥ by Ashish", the heart beating and floating little hearts.
- Lint, typecheck, build, Playwright tests pass; no console errors.

## Pixel critter, colours restored (2026-12-11)
- Bit redrawn as an original pixel critter (violet block, antenna, arms, two feet) in `BitBot.tsx`,
  so it no longer resembles any company's mascot. `TokenBot.tsx` and `PixelSky.tsx` removed.
- Section colours and their slow drifting glows restored to the earlier approved version (soft
  pastels, long feather), at the owner's request. Background plus/X sparkles removed.
- Section colours rebuilt as a slow OKLCH hue walk (lilac, orchid, rose, blush, peach, cream, sage, aqua, sky, periwinkle, lilac) at one lightness and low chroma; neighbours cross-fade directly (220px overlap), and the scroll dissolve now acts on content only, so seams never flicker.
- Palette re-walked to be mostly cool (lilac, periwinkle, sky, mint, blue, aqua, sage, butter, peach, rose, lilac) instead of four pinks in a row; the review section is blue to match its window card.
- Cards are frosted glass of their section's colour (backdrop blur), so they sink into the background; the review window frame and tab bar lost their fixed greys; turning borders now draw only in their ring.
- Removed every light inside cards (pointer light, hover ring, turning borders on the privacy and pricing cards); hover now just lifts the card with a section-coloured edge.
- Bit made smaller (58px docked, 44px on phones, 96px in the hero) and calmer: deeper indigo palette, no neon glow, slower bob, sway, antenna and steps; the speech bubble is frosted glass with a thin border and sits right beside Bit's head.

## Plain white background (2026-12-11)
- The page is plain white. Removed the per-section colour washes, drifting glow blobs, hero and
  section auroras (`Ambient.tsx` deleted), the pointer glow, the closing glow and the film grain.
- Cards are solid white with grey hairlines and neutral shadows; inner panels are light grey
  (#f6f7f9); section labels all use the indigo accent. Hero dot grid and threads kept.
- Lint, typecheck, build and Playwright tests pass (33 passed, 1 skipped); no horizontal overflow.
- Hero dot grid removed at the owner's request; only the thin threads remain behind the headline.

## Mac app: main window (2026-12-11)
Modeled on hearagent.app's dashboard (look only). Owner's choices: Diffloom's own pages, a
read-only Sessions board, Dock icon only while the window is open, Classic and Indigo themes.
SPEC amendment A33.

### Built
- Core (pure, tested): `SessionBoard.lanes`, `OverviewSummary.make` and `DayPart`,
  `CommandIndex.search`, `RuleCatalog.rows`, `Ago.text` in `Sources/DiffloomCore/Dashboard/`;
  15 new tests (most table-driven) in `DashboardTests.swift`.
- App (`App/Main/`): main window with sidebar and sheet; Overview (greeting, status card with the
  next step, ready groups, agent connections, tip); Groups (group list, group detail, inline diff,
  keyboard: ⇧⌘↩ approve group, ⌘↩ approve file, ⌘E editor); Sessions board; Risk rules (R1 to R10,
  on or off from risk.json, flags now); Activity (event log); Settings (General, Appearance,
  Agents, Notifications, AI review, About); ⌘K command palette; Go menu with ⌘1 to ⌘5 and ⌘,.
- Panel footer: "Open Diffloom" (⌘O) and Settings open the main window; About and Diagnostics
  open its pages. The Preferences, About, Sessions and Event log windows are gone; their content
  lives in the main window. `CaptureModel` lost the unused session-changes debug code.
- Debug-only screenshot switches: `DIFFLOOM_OPEN=main`, `DIFFLOOM_PAGE=<page or settings pane>`,
  `DIFFLOOM_DIFF=<file>`, `DIFFLOOM_SEARCH=<text>`, `DIFFLOOM_APPEARANCE=light|dark`,
  `DIFFLOOM_CLOSE_AFTER=<seconds>`; the theme with the launch argument `-theme indigo`.

### Checks
- `swift test`: 333 passed, 0 failed. `xcodegen generate`, `xcodebuild build`: succeeded, no warnings in the
  new files.
- In a clean `DIFFLOOM_HOME`, `tools/sim/run-scenario.sh coupon` passed; the main window showed
  the Coupon group on Overview and Groups, the inline diff of checkout.js, three sessions in Done,
  R10 with 3 flags, 17 events in Activity, and ⌘K found the group and sessions for "coup".
  Captured in Classic light, Classic dark and Indigo light and dark.
- Dock: panel only is a menu bar app (UIElement); with the main window open it is a normal app
  (Foreground); after the window closes it is a menu bar app again.

### Known gaps
- A main window that macOS restores at launch should get its Dock icon from a re-check after
  launch; the restore itself could not be reproduced on demand, so that path is untested.
- Clicking through approve, send back and revert in the main window was not done by hand; they
  call the same `ReviewModel` actions as the panel, which are tested in Core.

## Website: real app recordings in the review tour (2026-12-11)
The "A look inside" tour showed a hand-drawn HTML mock of an older window. It now plays screen
recordings of the real main window while a simulator scenario runs, so every change and flag in
them is one the rules really raised (A13). A first version used still screenshots with a slow
zoom; the owner wanted things happening inside the window, so it was replaced the same day.

### Built
- Scenario `tools/sim/scenarios/showcase.json` (+ expected file, added to the golden simulator
  tests): seven sessions, Claude Code and Codex. Groups: staging API change (red: `.env`, git
  push), coupon feature (yellow: three money flags), README tidy (green), search filters (in
  progress). One session waits for you, one is working.
- Website: `Tour.tsx` + `TourClip.tsx` play `public/tour/{groups,diff,risk,sessions}.{webm,mp4}`
  (2240 wide, 8 to 8.6 s each) in the same four tabs:
  - Groups: the list fills in live as the agents edit files.
  - Diff: three files' diffs open in turn, two get approved.
  - Risk: the rules table counts flags as they arrive, then the red group's flags.
  - Sessions: cards appear under Working, wait under Needs you, settle in Done.
  Each clip restarts when its tab is shown and holds its last frame; each tab stays as long as
  its clip (`TabItem.duration`). With motion off or reduced, or off screen, a still of the
  finished picture (`.webp`) shows instead. Old mock (`mockups/tour/`), its demo data, icons and
  CSS were removed. `next.config.ts` allows image quality 90.
- Debug only: `DIFFLOOM_SCRIPT="1 file coupon.js; 2.5 approve; ..."` drives the main window
  (`page`, `file`, `group`, `approve`, `close`) and leaves focus with the person's app.
- App fixes found in the recordings:
  - Groups: choosing a group no longer clears a file opened in it, and the group list is a
    themed list whose selection stays visible when the window is in the background (↑↓ still
    move).
  - The diff header wraps onto two lines when narrow, and its close button is part of the header.
  - Session cards without a group are no longer dimmed.
  - The sidebar and Overview count an agent as connected when Diffloom has heard from it, even
    without hooks found on this Mac (`Connection.agents`, `HookTarget.agent`, tested).

### Checks
- `swift test`: 335 passed, 0 failed. `xcodegen generate`, `xcodebuild build`: succeeded.
- `run-scenario.sh showcase`: PASS (B's wait is now 1.5 s instead of 4; timing only).
- Web: lint, typecheck, build pass; Playwright 33 passed, 1 skipped. In Chromium the clips load
  (WebM), play from the start and the tabs move on when each ends.

### To record the clips again
Recording only ever captures the Debug app's own window (`screencapture -l <window id>` about 15
times a second); nothing else on screen. For each clip: an empty `DIFFLOOM_HOME`; the Debug app
with `DIFFLOOM_OPEN=main DIFFLOOM_PAGE=<page> DIFFLOOM_APPEARANCE=light -theme indigo` and a
`DIFFLOOM_SCRIPT`; the `diffloom-sim` binary running `showcase --delay 0.05` during the capture
(Groups, Risk, Sessions) or before it (Diff). Frames are timed by their capture time, put on
white, blended to 30 fps and cut to about 8 s with ffmpeg (H.264 MP4 and VP9 WebM).

## Website: landscape desktop in the hero demo (2026-12-11)
- The hero demo's desktop was a purple gradient; it is now a photo of mountains above a sea of
  clouds at dusk (`web/public/hero/landscape.webp`, 2800 px, 290 KB). Unsplash photo
  `photo-1506905925346-21bda4d32df4`, Unsplash License (free for commercial use, no attribution
  required), served from the site so visitors make no third-party request. A faint dark veil
  keeps the white threads readable; the fake menu bar now blurs what is behind it.
- Lint, typecheck, build pass; Playwright 33 passed, 1 skipped. Checked at 1440 px and 390 px.

## Website: rules table removed (2026-12-11)
- The owner found the "Caught before you read a line" rules table too detailed for the landing
  page. Removed the section, its rule list (`web/lib/rules.ts`), its CSS and Bit's line for it.
  The review tour's Risk caption now says it in one line: "Every change is checked for risk.
  Red means stop and look, yellow means look closely."
- Lint, typecheck, build pass; Playwright 33 passed, 1 skipped (one earlier run timed out while
  the Mac was under heavy load, load average 75; it passed once the load settled).

## Website: shorter comparison (2026-12-11)
- "Isn't this just git diff?" was a seven-row, three-column table with notes under every mark
  and a footnote. Now: five rows, git diff against Diffloom only, no notes, 760 px wide, with
  "Works with Claude Code and Codex." below. Only what the app does today; "In development"
  stays on the Diffloom column (A13). The vague "agent tools" column and its caveats are gone.
- Lint, typecheck, build pass; Playwright 33 passed, 1 skipped. Checked at 1440 px and 390 px.

## Mac app: light by default (2026-12-11)
- The app opens in light mode whatever the Mac is set to. Settings, Appearance has Light (the
  default), Dark and Match system; the choice applies at once to the main window and the menu
  bar panel and is kept across launches (`Appearance` in `App/Main/Theme.swift`, applied at
  launch). SPEC A33 and DESIGN.md updated.
- Checks: `swift test` 335 passed; `xcodegen generate`, `xcodebuild build` succeeded. With the Mac
  in Dark mode and no saved choice, the main window opened light.

## Website: Bit removed (2026-12-11)
- The owner found the pixel mascot unnecessary. Removed `BitBot.tsx`, `BitGuide.tsx`,
  `mascot.css`, its hook in the layout and its spot beside the hero headline; DESIGN.md no
  longer describes it.
- Lint, typecheck, build pass; Playwright 33 passed, 1 skipped.

## Website: Free, Plus and Pro plans (2026-12-11)
- The pricing section ("One plan. Simple.") is now "Start free. Upgrade when you need more."
  with three cards from `site.pricing.plans`: Free $0 (available now, Download button), Plus
  $9 / month and Pro $19 / month (both "Coming soon", no buy button). Plus: unlimited agents
  and projects, send back and resume, hunk undo, alerts, own risk rules, 30 days of history.
  Pro: AI review on the user's own Claude login, search and export of past reviews, new
  features first, priority support. Prices and split chosen by the owner.
- A13: a note under the cards says everything in the app today is free during early access.
  Not built yet in the app: the Free limits (2 agents at once), licence keys (to be checked
  offline, keeping "no account, no network"), review search and export.
- The structured data still offers only the free download.
- Lint, typecheck, build pass; Playwright 33 passed, 1 skipped. Checked at 1440 px and 390 px.

## Website: corner video (2026-12-12)
- Like hearagent.app's "watch it with sound" card: `web/components/ui/VideoPeek.tsx` on the home
  page shows a muted, looping preview of the v3 marketing video in the bottom-right corner once
  the hero is scrolled past (tablet width up, above the Pause animations switch). Pressing it
  opens a dialog that plays the full 55 s video with sound; Escape, the close button or a click
  outside closes and pauses it; the cross hides the card for the visit. Follows the motion switch
  and reduced motion. DESIGN.md updated.
- Video files in `web/public/video/`: full 1080p 30 fps with sound (6.9 MB, loaded only when
  opened), 360p muted preview (648 KB), poster (34 KB).
- New Playwright test for open with sound, Escape and hide. Lint, typecheck, build pass;
  Playwright 34 passed, 1 skipped.

## Website: no top strip, no floating pause button (2026-12-12)
- Removed the dark "Early access is open" strip above the nav (`Announcement`, its config and its
  CSS), as the owner asked.
- Removed the round Pause button in the bottom-right corner. The switch itself stays, because the
  page has moving pictures and a way to stop them is required: it is now a plain "Pause
  animations" text button in the footer's bottom row (still in the menu on phones, still hidden
  under reduced motion). The corner video card moved down to the corner. DESIGN.md updated.
- Lint, typecheck, build pass; Playwright 34 passed, 1 skipped.

## Plugin: Diffloom skills for Claude Code (2026-12-17)
- `plugin/`: skills `review`, `send-back`, `rules` and a stdlib scanner (`scripts/scan.py`) that
  ports the risk rules and grouping. `.claude-plugin/marketplace.json` lists it;
  `scripts/package-plugin.sh` builds `dist/diffloom-{review,send-back,rules}.zip` (one skill each,
  as Agensi's creator pages ask; the zip skills are named `diffloom-<skill>`).
- Chosen by the owner: R4 never fires (a diff holds no commands); staged changes are scanned too
  and marked "staged"; three zips instead of one; binary content is skipped but name rules apply.
- Checks: plugin tests 57 passed (Python 3.14 and 3.9); `swift test` 335 passed, as before;
  `claude plugin validate ./plugin --strict` and `.` passed (one directory warning: no icon).
- Parity, coupon: the app (real run, scratch home) and the scanner give the same group, colour,
  flags and reasons. Other scenarios: single and mixed match; overlap (no overlap detection),
  risky (no R4), stuck (no sessions: green, not in progress), prod and showcase (no sessions or
  prompts so fewer joins, no command flags; prod's `.env` is git-ignored so not scanned).
- Found in the app, not changed here: (1) `git diff` can rewrite the git index despite
  `--no-optional-locks`; `GitRunner` lacks `-c diff.autoRefreshIndex=false`. (2) Likely: Swift
  does not split CRLF text at "\n", so CRLF files may parse wrongly (only the Swift behaviour
  was checked).
- Not done: Agensi upload not tried; no plugin icon; `send-back` and `rules` not run inside
  Claude Code (their scanner commands are tested).

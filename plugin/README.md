# Diffloom plugin

The review engine of [Diffloom](https://diffloom.co.in) as Claude Code skills: it groups your
uncommitted changes and flags the risky ones.

| Skill | Ask for it like this |
|---|---|
| `/diffloom:review` | "review my changes", "is this safe to commit", "check before I push" |
| `/diffloom:send-back` | "write a fix prompt for the agent" |
| `/diffloom:rules` | "why was this flagged", "turn off R10" |

Needs git and Python 3.9 or later. No other dependencies, no network calls, no telemetry.
The scanner only runs git commands that read, and never changes your files or git state.
It never prints a secret it found, only the kind, file and line.

## Install

```
/plugin marketplace add ashishnanda19/DiffLoom
/plugin install diffloom@diffloom
```

Or from a checkout: `claude --plugin-dir ./plugin`.

## The scanner on its own

```bash
python3 plugin/scripts/scan.py --text          # this repository
python3 plugin/scripts/scan.py ../shop --base main
```

## What it cannot do

It has **no hooks, no session record, no revert and no live session status**, so it cannot say
which agent session made a change. It reviews the working tree and the staged changes against
`HEAD`, or against a ref you pass with `--base`. For live sessions, per-session attribution
and revert with backup, use the Diffloom Mac app.

A clean result means no rule fired, not that the code is right.

## Differences from the Mac app

- The comparison is with `HEAD` (or `--base`), not with each session's copy from before, so
  your own uncommitted work is reviewed too.
- R4 (publishing commands) and the command side of R8 never fire: a diff holds no commands.
- No overlap detection, and no grouping by shared prompt, session or worktree.
- Group names are file names, not the prompt.
- Staged changes are scanned as well; a flag found only there is marked "staged".
- "Same folder within 10 minutes" uses file modification times.
- Custom patterns use Python's regular expression syntax.

## Settings

`.diffloom.json` in the repository root, with the field names of the app's `risk.json`. See
the `rules` skill. A repository's own file can switch checks off, so the report says when one
is in use.

## Develop

```bash
python3 -B -m unittest discover -s plugin/tests
claude plugin validate ./plugin --strict
scripts/package-plugin.sh      # dist/diffloom-{review,send-back,rules}.zip
```

MIT licence.

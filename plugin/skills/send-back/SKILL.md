---
name: send-back
description: "Turn Diffloom risk flags into one prompt to paste to the coding agent that made the change. Use when the user says \"send this back\", \"write a fix prompt\", \"tell the agent to fix these\" or asks for a prompt covering the flagged changes."
---

# Diffloom send-back

Build one prompt from the flags the user picks and an optional note.

## 1. Get the flags

From inside the user's repository:

```bash
python3 "${CLAUDE_PLUGIN_ROOT}/scripts/scan.py" --text
```

Show the numbered flags. Tick by default every flag whose severity is `critical` or
`warning`; leave `review` flags unticked (they are "look carefully" notes). Ask which to
include and whether to add a note, unless the user already said.

## 2. Build the prompt

Pass the ticked numbers. Send the note on standard input so the shell does not read it:

```bash
python3 "${CLAUDE_PLUGIN_ROOT}/scripts/scan.py" --prompt "1,3" --note - <<'NOTE'
The user's note, as they wrote it.
NOTE
```

Use `--prompt none` for a note alone, and leave out `--note -` when there is no note. Add
`--base <ref>` to both commands if the review used one. The numbers come from the files as
they are now, so run both steps together and do not edit in between.

Show the output unchanged in a code block for the user to paste. Do not add to it, and never
add the text of a secret. Do not send it anywhere yourself.

## What this cannot do

There are no hooks and no session record, so it cannot tell which agent made a change, show
whether a session is still running, or resume it: the user pastes the prompt into the right
one. It cannot revert. It reads the working tree and staged changes against `HEAD` or a ref
you pass. The Diffloom Mac app (https://diffloom.co.in) tracks live sessions, attributes
files to them and reverts with a backup.

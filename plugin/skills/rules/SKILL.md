---
name: rules
description: "Explain the Diffloom risk rules R1 to R10, why one fired on the current changes, and how to tune them with .diffloom.json. Use when the user asks \"why was this flagged\", \"what does R3 mean\", \"what are the Diffloom rules\", \"turn off a rule\" or \"change what Diffloom checks\"."
---

# Diffloom rules

Answer only from this page and the scanner. If neither covers the question, say so.

To see why a flag fired on the current changes:

```bash
python3 "${CLAUDE_PLUGIN_ROOT}/scripts/scan.py"
```

The exact patterns are the `DEFAULTS` table at the top of `scan.py`. Read them there when
asked for one.

## The rules

| Id | Name | Severity | Fires when | Settings |
|---|---|---|---|---|
| R1 | Sensitive file | critical | A changed file is named `.env*`, `*.pem`, `*.key`, `id_rsa*`, `credentials*` or `secrets*` | `sensitiveFiles` |
| R2 | Secret-looking text | critical | An added line holds an AWS access key id, an `sk-` key of 20 or more characters, or a private key header. The text is never shown | `secretPatterns` |
| R3 | Tests weakened | critical | A test is skipped, a test file loses more assertions than it gains, or a test file is deleted and not moved. Documentation is ignored | `skipPatterns`, `skipAnywherePatterns`, `assertionPatterns` |
| R4 | Publishing command | critical | A command such as `git push` or `npm publish` was run. **Never fires here**: a diff holds no commands. The Mac app sees them | `publishCommands` |
| R5 | CI or infrastructure | warning | Workflows, Dockerfiles, Compose, Terraform, Kubernetes, Helm, GitLab, Jenkins or CircleCI files, or a YAML file that adds `apiVersion:` | `infrastructureFiles` |
| R6 | Dependencies | warning | A package manifest changes, or a lockfile changes by 100 lines or more | `dependencyFiles`, `lockfiles`, `lockfileLines` |
| R7 | Migration or schema | warning | A database migration or schema file changes | `migrationFiles` |
| R8 | Destructive pattern | warning | An added line has `rm -rf`, `DROP TABLE`, `TRUNCATE TABLE`, `chmod 777`, or a download piped into a shell. Documentation is ignored | `destructivePatterns` |
| R9 | Large deletion | warning | Lines lost (removed minus added) are over 200, or over 40 percent of a file that had 10 or more lines. A moved file does not count | `largeDeletionLines`, `largeDeletionShare`, `shareMinimumLines` |
| R10 | Money-sensitive | review | `payment`, `billing`, `price`, `discount`, `coupon` or `checkout` is in the file name, or in an added or removed line. Documentation and lockfiles count by name only | `moneyWords` |

Documentation means `*.md`, `*.mdx`, `*.txt`, `*.rst` (`documentationFiles`).

A group is **red** with any critical flag, **yellow** with any other flag, **green** with none.
The verdicts are Do not push, Review first and Safe to commit.

## Grouping

Files are joined when one uses a name the other changed (weight 4; JavaScript, TypeScript,
Python, Swift) or one tests the other by name (weight 3). "Same folder, modified within 10
minutes" (weight 1) is listed as a reason but cannot join files by itself. The rest go to
"Other changes".

## Tuning: `.diffloom.json`

Put it in the repository root. Name only what differs; other fields keep their defaults. A
list replaces the default list, it does not add to it, so keep the entries you still want.

```json
{
  "enabled": ["R1", "R2", "R3", "R5", "R6", "R7", "R8", "R9"],
  "moneyWords": ["payment", "invoice"],
  "largeDeletionLines": 500
}
```

Path patterns: `*.ext` matches a file name, `a/b` the end of a path, `name/` a folder
anywhere. Text patterns are regular expressions (Python syntax here). One bad value or
pattern makes the scanner ignore the whole file and say so. These are the same field names as
the Mac app's `risk.json`.

Only change this file when the user asks. It can switch checks off, so say which ones a
change would disable.

## What this cannot do

No hooks, session record, live status or revert, and no knowledge of which agent made a
change: the scanner reads the working tree and staged changes against `HEAD` or `--base
<ref>`. The Diffloom Mac app (https://diffloom.co.in) has those.

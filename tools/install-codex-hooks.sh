#!/bin/bash
# Adds Diffloom's hooks to Codex's hooks.json, or removes them. Other hooks (yours, or
# another tool's) are kept. It backs the file up, shows the exact change and asks first.
# Codex skips new or changed hooks until you trust them with /hooks; this cannot do that.
set -euo pipefail

usage() {
  echo "Usage: tools/install-codex-hooks.sh [--uninstall] [--yes]"
  echo "  --uninstall  remove only the hooks whose command contains diffloom-hook"
  echo "  --yes        do not ask before writing"
}

ACTION=install
ASK=yes
for argument in "$@"; do
  case "$argument" in
    --uninstall) ACTION=uninstall ;;
    --yes) ASK=no ;;
    -h | --help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done

command -v jq >/dev/null || { echo "jq is needed: brew install jq" >&2; exit 1; }

root="$(cd "$(dirname "$0")/.." && pwd)"
codex_home="${CODEX_HOME:-$HOME/.codex}"
settings="$codex_home/hooks.json"
shim="$HOME/.diffloom/bin/diffloom-hook"
events='["SessionStart","UserPromptSubmit","PreToolUse","PermissionRequest","PostToolUse","Stop","SessionEnd"]'
# Kept literal: Codex runs it through a shell, which expands $HOME.
hook='$HOME/.diffloom/bin/diffloom-hook codex'

# strip removes our handlers, and any group, event or "hooks" key they leave empty.
program='
def ours: (.command? // "" | tostring) | contains("diffloom-hook");
def strip:
  if ([.hooks?[]?[]?.hooks[]? | select(ours)] | length) == 0 then .
  else
    .hooks |= with_entries(
      (any(.value[]?.hooks[]?; ours)) as $touched
      | .value |= [ .[]
          | if any(.hooks[]?; ours)
            then (.hooks |= map(select(ours | not))) | select(.hooks | length > 0)
            else . end ]
      | select(($touched | not) or (.value | length > 0)))
    | if .hooks == {} then del(.hooks) else . end
  end;
strip
| if $action == "install" then
    reduce $events[] as $event (.;
      .hooks[$event] += [{hooks: [{type: "command", command: $hook, timeout: 5}]}])
  else . end'

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

if [ -f "$settings" ]; then
  cp "$settings" "$work/before.json"
else
  echo '{}' >"$work/before.json"
fi

if ! jq -e 'type == "object"' "$work/before.json" >/dev/null 2>&1; then
  echo "$settings is not a JSON object. Nothing was changed." >&2
  exit 1
fi

jq --arg action "$ACTION" --arg hook "$hook" --argjson events "$events" \
  "$program" "$work/before.json" >"$work/after.json"

trust_notice() {
  echo
  echo "Next: open Codex and run /hooks. New or changed hooks are skipped until you review"
  echo "and trust them there. Diffloom does not bypass that step."
  if grep -Eqs '^[[:space:]]*(codex_)?hooks[[:space:]]*=[[:space:]]*false' "$codex_home/config.toml"; then
    echo
    echo "Note: $codex_home/config.toml turns hooks off ([features] hooks = false)."
    echo "Codex will ignore every hook until you remove that line. This script does not edit it."
  fi
}

copy_shim() {
  mkdir -p "$(dirname "$shim")"
  install -m 755 "$root/scripts/diffloom-hook" "$shim"
}

# Compare as JSON, so formatting alone never counts as a change.
if jq -e -n --slurpfile a "$work/before.json" --slurpfile b "$work/after.json" '$a == $b' >/dev/null; then
  if [ "$ACTION" = install ]; then
    copy_shim
    echo "Already installed. Settings unchanged; the hook script is up to date."
    trust_notice
  else
    echo "No Diffloom hooks in $settings. Nothing to remove."
  fi
  exit 0
fi

echo "Change to $settings:"
echo
diff -u -L current -L proposed "$work/before.json" "$work/after.json" || true
echo

if [ "$ASK" = yes ]; then
  printf 'Write this change? [y/N] '
  answer=""
  read -r answer || true
  case "$answer" in
    y | Y | yes) ;;
    *) echo; echo "Nothing was changed."; exit 1 ;;
  esac
fi

if [ "$ACTION" = install ]; then
  copy_shim
fi

mkdir -p "$(dirname "$settings")"
if [ -f "$settings" ]; then
  backup="$settings.diffloom-backup-$(date +%Y%m%d-%H%M%S)"
  cp -p "$settings" "$backup"
  echo "Backup: $backup"
  # Write beside the real file, then swap, keeping its permissions and any symlink.
  target="$(readlink -f "$settings")"
  cp -p "$target" "$target.diffloom-new"
  cat "$work/after.json" >"$target.diffloom-new"
  mv "$target.diffloom-new" "$target"
else
  cp "$work/after.json" "$settings"
fi

if [ "$ACTION" = install ]; then
  echo "Installed. Codex sessions report to Diffloom once the hooks are trusted."
  trust_notice
else
  echo "Removed. The hook script stays, so sessions already running do not hit errors."
fi

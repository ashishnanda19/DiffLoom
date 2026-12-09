#!/bin/bash
# Builds Diffloom.app, signs it, and puts it in a DMG.
#
#   scripts/build-release.sh            Developer ID sign, notarize, staple, DMG. Needs the paid
#                                       Apple Developer Program (see below).
#   scripts/build-release.sh --adhoc    Same build and DMG, signed "to run locally". No notarization,
#                                       so another Mac's Gatekeeper will refuse it. For trying the
#                                       build and the DMG on this Mac.
#
# Release mode reads these environment variables:
#   DEVELOPER_ID     the certificate name, e.g. "Developer ID Application: Your Name (TEAMID1234)"
#   NOTARY_PROFILE   a keychain profile made once with:
#                    xcrun notarytool store-credentials <name> --apple-id <id> --team-id <TEAM> --password <app-specific password>
#   BUNDLE_ID        optional. Overrides the bundle id in project.yml (com.ashish.diffloom). Keep it stable:
#                    notifications, the login item and settings are tied to it.
#
# Output goes to build/release/: Diffloom.xcarchive, Diffloom.app, Diffloom-<version>.dmg
set -euo pipefail

usage() {
  sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'
}

MODE=release
for argument in "$@"; do
  case "$argument" in
    --adhoc) MODE=adhoc ;;
    -h | --help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
out="$root/build/release"

fail() { echo "build-release: $*" >&2; exit 1; }
step() { echo; echo "==> $*"; }

command -v xcodegen >/dev/null || fail "xcodegen is needed: brew install xcodegen"

identity="-"
if [ "$MODE" = release ]; then
  [ -n "${DEVELOPER_ID:-}" ] || fail "DEVELOPER_ID is not set. See: $0 --help"
  [ -n "${NOTARY_PROFILE:-}" ] || fail "NOTARY_PROFILE is not set. See: $0 --help"
  security find-identity -v -p codesigning | grep -qF "$DEVELOPER_ID" \
    || fail "no signing certificate named \"$DEVELOPER_ID\" in the keychain"
  xcrun notarytool history --keychain-profile "$NOTARY_PROFILE" >/dev/null 2>&1 \
    || fail "notarytool cannot use the profile \"$NOTARY_PROFILE\" (run store-credentials first)"
  identity="$DEVELOPER_ID"
fi

version="$(sed -n 's/.*MARKETING_VERSION: *"\{0,1\}\([0-9][0-9.]*\)"\{0,1\}.*/\1/p' project.yml | head -1)"
[ -n "$version" ] || fail "could not read MARKETING_VERSION from project.yml"
app="$out/Diffloom.app"
dmg="$out/Diffloom-$version.dmg"

step "Generating the project"
xcodegen generate >/dev/null

step "Archiving ($MODE, version $version)"
rm -rf "$out"
mkdir -p "$out"
settings=(
  CODE_SIGN_STYLE=Manual
  "CODE_SIGN_IDENTITY=$identity"
  ENABLE_HARDENED_RUNTIME=YES
)
[ "$MODE" = release ] && settings+=("OTHER_CODE_SIGN_FLAGS=--timestamp")
[ -n "${BUNDLE_ID:-}" ] && settings+=("PRODUCT_BUNDLE_IDENTIFIER=$BUNDLE_ID")
xcodebuild archive \
  -scheme Diffloom -configuration Release -destination 'generic/platform=macOS' \
  -archivePath "$out/Diffloom.xcarchive" "${settings[@]}" -quiet
ditto "$out/Diffloom.xcarchive/Products/Applications/Diffloom.app" "$app"

step "Checking the signature"
codesign --verify --deep --strict --verbose=2 "$app"
codesign -d --entitlements - "$app" 2>/dev/null | grep -q "automation.apple-events" \
  || fail "the apple-events entitlement is missing from the signed app"
[ -f "$app/Contents/Resources/diffloom-hook" ] || fail "the hook script is not inside the app"
if [ "$MODE" = release ]; then
  codesign -d --verbose=2 "$app" 2>&1 | grep -q "flags=.*runtime" \
    || fail "hardened runtime is not on; notarization would refuse it"
fi

notarize() {
  # notarytool exits 0 even when Apple rejects the file, so read the status.
  local file="$1" result
  result="$(xcrun notarytool submit "$file" --keychain-profile "$NOTARY_PROFILE" --wait 2>&1)" \
    || { echo "$result" >&2; fail "notarytool failed"; }
  echo "$result" | tail -4
  echo "$result" | grep -q "status: Accepted" || {
    id="$(echo "$result" | sed -n 's/^ *id: //p' | head -1)"
    echo "Why it was refused: xcrun notarytool log $id --keychain-profile $NOTARY_PROFILE" >&2
    fail "Apple did not accept $(basename "$file")"
  }
}

if [ "$MODE" = release ]; then
  step "Notarizing the app"
  ditto -c -k --keepParent "$app" "$out/Diffloom.zip"
  notarize "$out/Diffloom.zip"
  rm "$out/Diffloom.zip"
  xcrun stapler staple "$app"
fi

step "Making the DMG"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
ditto "$app" "$stage/Diffloom.app"
ln -s /Applications "$stage/Applications"
hdiutil create -volname "Diffloom" -srcfolder "$stage" -ov -format UDZO "$dmg" >/dev/null

if [ "$MODE" = release ]; then
  codesign --sign "$identity" --timestamp "$dmg"
  step "Notarizing the DMG"
  notarize "$dmg"
  xcrun stapler staple "$dmg"
  spctl -a -t open --context context:primary-signature -v "$dmg"
  spctl -a -t exec -v "$app"
fi

step "Checking the DMG opens and holds the app"
mount="$(mktemp -d)"
hdiutil attach "$dmg" -nobrowse -readonly -mountpoint "$mount" >/dev/null
trap 'hdiutil detach "$mount" -quiet 2>/dev/null || true; rm -rf "$stage" "$mount"' EXIT
codesign --verify --deep --strict "$mount/Diffloom.app"
[ -L "$mount/Applications" ] || fail "the DMG has no Applications link"

echo
echo "Done: $dmg"
if [ "$MODE" = adhoc ]; then
  echo "Ad-hoc signed, not notarized: other Macs show a Gatekeeper warning and the user must click Open Anyway (see README, First launch). For no warning, run without --adhoc, with a Developer ID."
else
  echo "Signed, notarized and stapled."
fi

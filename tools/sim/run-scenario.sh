#!/bin/bash
# Plays a fake-agent scenario into the running Diffloom app, then checks what it recorded.
#   tools/sim/run-scenario.sh coupon [--yes] [--delay seconds]
# The scenario's sandbox (sandbox-shop, or sandbox-acme for "prod") is first returned to its
# first commit; a copy of what it held is kept in sandbox-<name>-backups/. No command in a scenario is ever run.
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
[ -d "$root/sandbox-shop" ] || "$root/tools/sim/make-sandbox.sh"
[ -d "$root/sandbox-acme" ] || "$root/tools/sim/make-prod-sandbox.sh"

package="$root/Packages/DiffloomCore"
swift build --package-path "$package" --product diffloom-sim >/dev/null
exec "$(swift build --package-path "$package" --show-bin-path)/diffloom-sim" --repo "$root" "$@"

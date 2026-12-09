#!/bin/bash
# Creates sandbox-acme/, a production-sized git repository (an online store's API: server,
# services, database migrations, tests, CI, Docker, Terraform, docs). It is the place the
# scale scenarios (prod) play in. The main repository ignores it.
# An argument creates it somewhere else (the tests do).
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
acme="${1:-$root/sandbox-acme}"

if [ -e "$acme" ]; then
  echo "sandbox-acme already exists, leaving it alone: $acme"
  exit 0
fi

mkdir "$acme"
cp -R "$root/tools/sim/acme-template/." "$acme/"

git -C "$acme" init -q -b main
git -C "$acme" add .
git -C "$acme" -c user.name="Sandbox" -c user.email="sandbox@example.com" \
  -c commit.gpgsign=false commit -q -m "Initial acme"

echo "Created $acme ($(git -C "$acme" ls-files | wc -l | tr -d ' ') files)"

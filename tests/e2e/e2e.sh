#!/usr/bin/env bash
# End to end check: a fresh `contentbox install` on a real database, run the migrations,
# boot the server and expect the web installer (/cbInstaller) to answer.
#
# Usage:  tests/e2e/e2e.sh <databaseType> [extra `contentbox install` args...]
#   e.g.  tests/e2e/e2e.sh SQLite
#         tests/e2e/e2e.sh MySQL8 databaseUsername=root databasePassword=secret
#
# Needs `box` (bx-cli) on the PATH. Environment overrides:
#   E2E_CONTENTBOX_VERSION  ContentBox installer version, default 7.2.0-snapshot
#   E2E_SITE_DIR            Where the site is created, default a temp folder
#   E2E_PORT                Port of the test server, default 8585
set -uo pipefail

DB="${1:?Usage: e2e.sh <databaseType> [install args...]}"
shift
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
VERSION="${E2E_CONTENTBOX_VERSION:-7.2.0-snapshot}"
PORT="${E2E_PORT:-8585}"
SITE="${E2E_SITE_DIR:-$(mktemp -d)}"
MODULES="${COMMANDBOX_HOME:-$HOME/.CommandBox}/cfml/modules"

step() { echo; echo "=== $* ==="; }
fail() { echo "::error::$*"; exit 1; }

step "Load the CLI under test into bx-cli"
# --system installs into the CommandBox home, not into the current folder
box install commandbox-migrations commandbox-boxlang --system >/dev/null 2>&1 || true
mkdir -p "$MODULES"
rm -rf "$MODULES/contentbox-cli"
cp -r "$ROOT" "$MODULES/contentbox-cli"
rm -rf "$MODULES/contentbox-cli/.git"

step "contentbox install ($DB, ContentBox $VERSION)"
mkdir -p "$SITE"
cd "$SITE" || fail "cannot enter $SITE"
box contentbox install name=e2e databaseType="$DB" contentboxVersion="$VERSION" "$@" >install.log 2>&1 &
PID=$!
# The CLI JVM can linger after it printed the last line, so wait for the marker and stop only that process
for _ in $(seq 1 360); do
	grep -q "installation is done" install.log 2>/dev/null && break
	kill -0 "$PID" 2>/dev/null || break
	sleep 5
done
grep -q "installation is done" install.log || { tail -40 install.log; fail "contentbox install did not finish"; }
kill "$PID" 2>/dev/null || true

step "Layout check"
if [ -d lib/modules/contentbox ] && [ ! -d modules/contentbox ]; then
	echo "::warning::The $VERSION installer puts ContentBox in lib/modules/contentbox (CONTENTBOX-1583), moving it"
	mv lib/modules/contentbox modules/contentbox
fi
[ -d modules/contentbox/migrations ] || fail "modules/contentbox/migrations is missing"

step "Migrations"
box migrate install manager=contentbox >migrate.log 2>&1 || { cat migrate.log; fail "migrate install failed"; }
box migrate up manager=contentbox >>migrate.log 2>&1 || { tail -60 migrate.log; fail "migrate up failed"; }
if grep -qiE "exception|error:|failed" migrate.log; then
	tail -60 migrate.log
	fail "the migrations reported errors"
fi

step "Boot and check /cbInstaller"
box server restart port="$PORT" openbrowser=false >server.log 2>&1 || { tail -40 server.log; fail "server did not start"; }
CODE=000
for _ in $(seq 1 30); do
	CODE=$(curl -s -o page.html -w '%{http_code}' -L "http://127.0.0.1:$PORT/cbInstaller" || true)
	[ "$CODE" = "200" ] && break
	sleep 5
done
box server stop >/dev/null 2>&1 || true
[ "$CODE" = "200" ] || { head -c 1500 page.html; fail "/cbInstaller answered $CODE"; }

echo
echo "E2E OK: $DB on ContentBox $VERSION"

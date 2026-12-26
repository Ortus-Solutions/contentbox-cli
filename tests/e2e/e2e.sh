#!/usr/bin/env bash
# End to end check: a fresh `contentbox install` on a real database, `contentbox setup`, boot the site,
# then a browser run (Playwright) that logs in to the admin. It records a video and takes screenshots.
#
# Usage:  tests/e2e/e2e.sh <databaseType> [extra `contentbox install` args...]
#   e.g.  tests/e2e/e2e.sh SQLite
#         tests/e2e/e2e.sh MySQL8 databaseUsername=root databasePassword=secret
#
# Needs `box` (bx-cli) on the PATH. Environment overrides:
#   E2E_CONTENTBOX_VERSION  ContentBox version, default 7-snapshot
#   E2E_ADMIN_PASSWORD      Password of the administrator the setup creates, default a random one
#   E2E_OUT                 Where the video, the screenshots and the logs go, default $E2E_SITE_DIR/e2e-output
#   E2E_BROWSER             Set to 0 to skip the browser run
#   E2E_SITE_DIR            Where the site is created, default a temp folder
#   E2E_PORT                Port of the test server, default 8585
set -uo pipefail

DB="${1:?Usage: e2e.sh <databaseType> [install args...]}"
shift
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
VERSION="${E2E_CONTENTBOX_VERSION:-7-snapshot}"
PORT="${E2E_PORT:-8585}"
SITE="${E2E_SITE_DIR:-$(mktemp -d)}"
MODULES="${COMMANDBOX_HOME:-$HOME/.CommandBox}/cfml/modules"
ADMIN_USER="admin"
ADMIN_PASS="${E2E_ADMIN_PASSWORD:-Cb-$(date +%s)-$RANDOM}"
OUT="${E2E_OUT:-$SITE/e2e-output}"

step() { echo; echo "=== $* ==="; }
fail() { echo "::error::$*"; exit 1; }

step "Load the CLI under test into bx-cli"
# The first bx-cli run installs its default modules (commandbox-migrations, commandbox-boxlang and the
# published contentbox-cli). Do it now, then put the checkout in place of the published contentbox-cli.
box version >/dev/null 2>&1 || true
mkdir -p "$MODULES"
rm -rf "$MODULES/contentbox-cli"
cp -r "$ROOT" "$MODULES/contentbox-cli"
rm -rf "$MODULES/contentbox-cli/.git"

# bx-cli caches command metadata on its first run, when it auto-installs the published contentbox-cli
# (1.x, with a required databaseUsername). Drop the cached entries so the commands under test are read again.
MDCACHE="${BOXLANG_HOME:-$HOME/.boxlang}/modules/bx-cli/src/system/mdCache"
if [ -d "$MDCACHE" ]; then
	grep -rl "contentbox" "$MDCACHE" 2>/dev/null | xargs -r rm -f
fi

step "contentbox install + setup ($DB, ContentBox $VERSION)"
mkdir -p "$SITE" "$OUT"
cd "$SITE" || fail "cannot enter $SITE"
box contentbox install name=e2e databaseType="$DB" contentboxVersion="$VERSION" adminEmail=e2e@example.com adminUsername="$ADMIN_USER" adminPassword="$ADMIN_PASS" "$@" >install.log 2>&1 &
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
	echo "::warning::The $VERSION package puts ContentBox in lib/modules/contentbox (CONTENTBOX-1583), moving it"
	mv lib/modules/contentbox modules/contentbox
fi
[ -d modules/contentbox/migrations ] || fail "modules/contentbox/migrations is missing"
[ -f .env ] || fail ".env is missing"

step "The admin password must not stay in the .env"
if grep -q "^CONTENTBOX_ADMIN_PASSWORD=.\+" .env; then
	fail "CONTENTBOX_ADMIN_PASSWORD is still in the .env after the setup"
fi
grep -q "^CONTENTBOX_ADMIN_USERNAME=$ADMIN_USER" .env || fail "the setup options are not in the .env"

step "The site answers"
# bx-cli does not always honour port=, so read the port the server really bound to
BOUND="$(grep -ho 'Binding HTTP on [0-9.]*:[0-9]*' install.log | tail -1 | sed 's/.*://')"
[ -n "$BOUND" ] && PORT="$BOUND"
echo "Server port: $PORT"
CODE=000
for _ in $(seq 1 30); do
	CODE=$(curl -s -o page.html -w '%{http_code}' -L "http://127.0.0.1:$PORT/" || true)
	[ "$CODE" = "200" ] && break
	sleep 5
done
[ "$CODE" = "200" ] || { head -c 1500 page.html; fail "/ answered $CODE"; }

if [ "${E2E_BROWSER:-1}" != "0" ]; then
	step "Browser run: log in to the admin (video and screenshots in $OUT)"
	SMOKE_DIR="$(mktemp -d)"
	( cd "$SMOKE_DIR" && npm init -y >/dev/null 2>&1 && npm install --silent playwright >/dev/null 2>&1 && npx playwright install --with-deps chromium >/dev/null 2>&1 ) \
		|| fail "cannot install Playwright"
	cp "$ROOT/tests/e2e/smoke.js" "$SMOKE_DIR/smoke.js"
	( cd "$SMOKE_DIR" && BASE="http://127.0.0.1:$PORT" OUT="$OUT" CB_USER="$ADMIN_USER" CB_PASS="$ADMIN_PASS" node smoke.js ) \
		|| { box server stop >/dev/null 2>&1 || true; fail "the browser run failed"; }
fi

box server stop >/dev/null 2>&1 || true
cp install.log "$OUT/" 2>/dev/null || true

echo
echo "E2E OK: $DB on ContentBox $VERSION"

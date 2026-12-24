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
# A snapshot is republished at the same URL, and the download CDN can keep serving the previous zip for hours.
# The BoxLang date binding fix (ContentBox #721) is in the new one, so when it is missing fetch the module zip
# again with a cache buster. Remove this once the snapshot build invalidates the CDN (CONTENTBOX-1596).
if ! grep -q "sqltype" modules/contentbox/migrations/init/seed_permissions.cfc 2>/dev/null; then
	case "$VERSION" in
		*-snapshot)
			BASE="${VERSION%-snapshot}"
			echo "::warning::The installed ContentBox predates the date binding fix, the download CDN probably serves a stale zip. Downloading $BASE again with a cache buster."
			FRESH="$(mktemp -d)"
			curl -fsSL -o "$FRESH/contentbox.zip" "https://downloads.ortussolutions.com/ortussolutions/contentbox/$BASE/contentbox-$BASE.zip?cachebust=$(date +%s)" || fail "cannot download the ContentBox $BASE zip"
			# Unzip over the folder, it also holds the module dependencies (cborm, cbsecurity...) that install fetched
			unzip -q -o "$FRESH/contentbox.zip" -d modules/contentbox || fail "cannot unzip the ContentBox $BASE zip"
			;;
	esac
	grep -q "sqltype" modules/contentbox/migrations/init/seed_permissions.cfc 2>/dev/null \
		|| fail "ContentBox $VERSION still predates the date binding fix (ContentBox #721)"
fi

step "Migrations"
box migrate install manager=contentbox >migrate.log 2>&1 || { cat migrate.log; fail "migrate install failed"; }
box migrate up manager=contentbox >>migrate.log 2>&1 || { tail -60 migrate.log; fail "migrate up failed"; }
if grep -qiE "exception|error:|failed" migrate.log; then
	tail -60 migrate.log
	fail "the migrations reported errors"
fi

step "Boot and check /cbInstaller"
box server restart port="$PORT" openbrowser=false >server.log 2>&1 || { tail -40 server.log; fail "server did not start"; }
# bx-cli does not always honour port=, so read the port the server really bound to
BOUND="$(grep -o 'Binding HTTP on [0-9.]*:[0-9]*' server.log | tail -1 | sed 's/.*://')"
[ -n "$BOUND" ] && PORT="$BOUND"
echo "Server port: $PORT"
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

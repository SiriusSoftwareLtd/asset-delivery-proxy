#!/usr/bin/env bash
# Checks and deploys the Worker from this machine.
#
#   pnpm ship          checks, deploys and verifies the tip of origin/main
#   pnpm ship --check  checks only; works on any clean commit
set -euo pipefail

URL=https://proxy.sirius.menu

die() {
    echo "ship: $*" >&2
    exit 1
}

CHECK_ONLY=false
case "$#:${1:-}" in
    0:) ;;
    1:--check) CHECK_ONLY=true ;;
    *) die "usage: pnpm ship [--check]" ;;
esac

for tool in git node pnpm curl; do
    command -v "$tool" >/dev/null || die "$tool is not installed"
done

ROOT="$(git rev-parse --show-toplevel)"
cd "$ROOT"

WANT="$(tr -d 'v' <.node-version | cut -d. -f1)"
[ "$(node -p 'process.versions.node.split(".")[0]')" -ge "$WANT" ] || die "Node $WANT or newer is required"

STATUS="$(git status --porcelain)" || die "cannot read the working tree"
[ -z "$STATUS" ] || die "the working tree is dirty; commit or stash first"

COMMIT="$(git rev-parse HEAD)"

require_main_tip() {
    git fetch --quiet origin main || die "cannot fetch origin"
    [ "$COMMIT" = "$(git rev-parse FETCH_HEAD)" ] || die "$COMMIT is not the tip of origin/main"
}

[ "$CHECK_ONLY" = true ] || require_main_tip

pnpm install --frozen-lockfile
pnpm typecheck
pnpm lint
ROBLOX_API_KEY=ci-test-key pnpm coverage

if [ "$CHECK_ONLY" = true ]; then
    echo "ship: checks passed for $COMMIT; nothing deployed"
    exit 0
fi

# main may have moved, or files changed, while the checks ran
require_main_tip
[ -z "$(git status --porcelain)" ] || die "the working tree changed during the checks"

# `pnpm deploy` is a pnpm command of its own, so the script needs `run`
pnpm run deploy

# the full verification needs a real Roblox key in .env and the private fixture file
if [ -f .env ] && [ -f "${ASSET_PROXY_TEST_ASSETS_FILE:-scripts/verify-production.assets.json}" ]; then
    ASSET_PROXY_URL="${ASSET_PROXY_URL:-$URL}" pnpm verify:production
else
    BODY="$(curl --fail --silent --show-error --max-time 20 --retry 5 --retry-all-errors "$URL/health")" \
        || die "deployed, but $URL/health does not answer"
    [ "$BODY" = OK ] || die "deployed, but $URL/health returned: $BODY"
    echo "ship: $URL/health is OK (full verification skipped: no .env or fixture file)"
fi

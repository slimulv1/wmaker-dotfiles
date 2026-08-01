#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
source "$SCRIPT_DIR/wm-build-lib.sh"

BUILD_DIR="$HOME/.cache/wmaker-build"
LAST_COMMIT_FILE="$HOME/GNUstep/scripts/.wmaker-last-commit"

cd "$BUILD_DIR" || exit 1

LATEST_HASH=$(git log -1 --format=%h origin/master 2>/dev/null)
LATEST_DATE=$(git log -1 --format=%ci origin/master 2>/dev/null)

echo "=== Window Maker Rebuild ==="
echo "Latest commit: $LATEST_HASH ($LATEST_DATE)"
echo ""

echo "[1/5] Fetching latest code..."
git fetch origin
git checkout master
git checkout -- configure.ac src/main.c 2>/dev/null || true
git clean -fdx
git pull --ff-only

echo ""
echo "[2/5] Regenerating build system..."
patch_wmaker_version
./autogen.sh

echo ""
echo "[3/5] Configuring..."
./configure --prefix=/usr --sysconfdir=/etc

echo "[4/5] Building..."
make -j"$(nproc)"

echo ""
echo "[5/5] Installing (sudo required)..."
sudo make install
sudo ldconfig || true

NEW_HASH=$(git log -1 --format=%h)
echo "$NEW_HASH" > "$LAST_COMMIT_FILE"
echo ""
echo "=== Window Maker updated successfully to commit $NEW_HASH ==="

echo ""
echo "Press Enter to close this terminal."
read -r || true

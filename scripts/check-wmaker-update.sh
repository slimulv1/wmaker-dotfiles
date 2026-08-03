#!/usr/bin/env bash

BUILD_DIR="$HOME/.cache/wmaker-build"
LAST_COMMIT_FILE="$HOME/GNUstep/scripts/.wmaker-last-commit"
REPO_URL="https://github.com/window-maker/wmaker.git"
REBUILD_SCRIPT="$HOME/GNUstep/scripts/do-wmaker-rebuild.sh"

if ! git config --global --get-all safe.directory 2>/dev/null | grep -qxF "$BUILD_DIR"; then
  git config --global --add safe.directory "$BUILD_DIR"
fi

if [ ! -d "$BUILD_DIR/.git" ]; then
    rm -rf "$BUILD_DIR" 2>/dev/null
    git clone "$REPO_URL" "$BUILD_DIR" 2>/dev/null
fi

cd "$BUILD_DIR" || exit 1

git fetch origin 2>/dev/null

LATEST_HASH=$(git log -1 --format=%h origin/master 2>/dev/null)
LATEST_DATE=$(git log -1 --format=%ci origin/master 2>/dev/null)

if [ -f "$LAST_COMMIT_FILE" ]; then
    LAST_BUILT=$(cat "$LAST_COMMIT_FILE")
else
    LAST_BUILT=""
fi

if [ "$LATEST_HASH" != "$LAST_BUILT" ] && [ -n "$LATEST_HASH" ]; then
    MESSAGE="Window Maker: commit $LATEST_HASH ($LATEST_DATE) is available"
    [ -n "$LAST_BUILT" ] && MESSAGE="$MESSAGE (current: $LAST_BUILT)"

    RESPONSE=1
    if command -v zenity &>/dev/null; then
        zenity --question --title="Window Maker Update" \
            --text="$MESSAGE\n\nRebuild and install now?" --width=420 2>/dev/null
        RESPONSE=$?
    elif command -v kdialog &>/dev/null; then
        kdialog --yesno "$MESSAGE\n\nRebuild and install now?"
        RESPONSE=$?
    elif command -v xmessage &>/dev/null; then
        xmessage -buttons "Yes:0,No:1" -default "No" "$MESSAGE"
        RESPONSE=$?
    elif [ -t 0 ]; then
        echo "$MESSAGE"
        echo "Rebuild and install now? (y/N): "
        read -r ans
        [ "$ans" = "y" ] || [ "$ans" = "Y" ] && RESPONSE=0
    fi

    if [ "$RESPONSE" -eq 0 ]; then
        chmod +x "$REBUILD_SCRIPT"
        if command -v x-terminal-emulator &>/dev/null; then
            x-terminal-emulator -e "$REBUILD_SCRIPT" &
        elif command -v xterm &>/dev/null; then
            xterm -fa monospace -fs 10 -geometry 100x30 -T "Window Maker Rebuild" -e "$REBUILD_SCRIPT" &
        elif command -v gnome-terminal &>/dev/null; then
            gnome-terminal --title="Window Maker Rebuild" -- "$REBUILD_SCRIPT" &
        elif command -v xfce4-terminal &>/dev/null; then
            xfce4-terminal --title="Window Maker Rebuild" -e "$REBUILD_SCRIPT" &
        elif command -v alacritty &>/dev/null; then
            alacritty --title "Window Maker Rebuild" -e "$REBUILD_SCRIPT" &
        elif command -v xterm &>/dev/null; then
            xterm --title "Window Maker Rebuild" "$REBUILD_SCRIPT" &
        elif command -v rxvt &>/dev/null; then
            rxvt -title "Window Maker Rebuild" -e "$REBUILD_SCRIPT" &
        else
            "$REBUILD_SCRIPT"
        fi
    fi
fi

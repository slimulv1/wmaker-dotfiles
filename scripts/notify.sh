#!/bin/bash
TITLE="${1:-OpenCode}"
MESSAGE="${2:-Check your terminal}"

notify-send -u critical "$TITLE" "$MESSAGE"

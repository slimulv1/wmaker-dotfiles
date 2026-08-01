#!/bin/bash

SCREENSHOT_DIR="$HOME/Pictures/Screenshots"
TMPFILE=$(mktemp /tmp/screenshot_XXXXXX.png)
rm -f "$TMPFILE"

scrot "$TMPFILE" 2>/dev/null

if [ ! -f "$TMPFILE" ]; then
  notify-send "Screenshot" "Failed to capture screenshot"
  exit 1
fi

CHOICE=$(echo -e "Copy to Clipboard\nSave to ~/Pictures/Screenshots\nCancel" | rofi -dmenu -p "Screenshot" -theme-str 'window {width: 30%;} listview {lines: 3;}')

case "$CHOICE" in
  "Copy to Clipboard")
    xclip -selection clipboard -t image/png -i "$TMPFILE" 2>/dev/null
    if [ $? -eq 0 ]; then
      notify-send "Screenshot" "Copied to clipboard"
    else
      notify-send "Screenshot" "Failed to copy to clipboard"
    fi
    rm -f "$TMPFILE"
    ;;
  "Save to"*)
    mkdir -p "$SCREENSHOT_DIR"
    FILENAME="$SCREENSHOT_DIR/$(date +%Y-%m-%d-%H%M%S).png"
    mv "$TMPFILE" "$FILENAME"
    notify-send "Screenshot" "Saved to $(basename "$FILENAME")"
    ;;
  *)
    rm -f "$TMPFILE"
    ;;
esac

#!/usr/bin/bash

export PATH="$HOME/GNUstep/scripts:$PATH"

WALLPAPER_DIR="$HOME/Pictures/Wallpapers/"
IMAGE_PICKER_CONFIG="$HOME/.config/rofi/wallpaper.rasi"
WALLPAPER_FILES=$(find "$WALLPAPER_DIR" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" \) | sort)
ROFI_MENU=""

while IFS= read -r WALLPAPER_PATH; do
  WALLPAPER_NAME=$(basename "$WALLPAPER_PATH")
  ROFI_MENU+="${WALLPAPER_NAME}\0icon\x1f${WALLPAPER_PATH}\n"
done <<<"$WALLPAPER_FILES"

SELECTED_WALLPAPER=$(echo -e "$ROFI_MENU" | rofi -dmenu \
  -p "" \
  -theme "$IMAGE_PICKER_CONFIG" \
  -markup-rows)

if [[ -n "$SELECTED_WALLPAPER" ]]; then
  SELECTED_PATH=$(printf '%s\n' "$WALLPAPER_FILES" | grep -Fx "$WALLPAPER_DIR/$SELECTED_WALLPAPER" | head -1)
  if [[ -z "$SELECTED_PATH" ]]; then
    SELECTED_PATH="${WALLPAPER_DIR%/}/$SELECTED_WALLPAPER"
  fi
  # Invalidate the previous wallpaper's color cache before applying the new
  # one, so no stale colors survive. wpg regenerates all template files fresh.
  rm -rf "$HOME/.cache/wal"
  wpg -a "$SELECTED_PATH" && wpg -s "$SELECTED_PATH" || { notify-send "Wallpaper" "Failed to apply $SELECTED_WALLPAPER"; exit 1; }
  walgen.py "$SELECTED_PATH" >/dev/null 2>&1
  wmwal.sh && notify-send "Wallpaper" "WindowMaker theme updated"
  dunstwal.sh && notify-send "Wallpaper" "Dunst theme updated"
  conkywal.sh
  kittywal.sh
  xtermwal.sh
  update-opencode-theme.sh
  cat > "$HOME/GNUstep/scripts/fehbg.sh" <<-EOF
#!/bin/sh
feh --no-fehbg --bg-fill '${SELECTED_PATH//\'/\'\\\'\'}'
EOF
  chmod +x "$HOME/GNUstep/scripts/fehbg.sh"
  notify-send "Wallpaper" "Theme applied successfully"
fi

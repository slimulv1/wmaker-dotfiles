#!/usr/bin/bash

KEYBINDS=(
  "Mod4+Return:Terminal (kitty):kitty"
  "Mod4+r:Rofi Launcher:rofi -show drun"
  "Mod4+w:Change Wallpaper:/home/magnus/GNUstep/scripts/wallpaper.sh"
  "Mod4+f:File Browser:rofi -show filebrowser"
  "Mod4+Tab:Window Switcher:rofi -show window"
  "Mod4+Delete:Lock Screen:betterlockscreen -l blur"
  "Print:Screenshot:/home/magnus/GNUstep/scripts/screenshot.sh"
  "Mod4+Q:Close Window:"
  "Mod4+Shift+Up:Shade Window:"
  "Mod4+Left/Right/Up/Down:Focus Window Direction:"
  "Mod4+m <key>:Mark Window:"
  "Mod4+j <key>:Jump to Marked Window:"
  "Mod4+k <key>:Bring Marked Window:"
  "Mod4+u <key>:Unset Window Mark:"
  "Mod4+x <key>:Swap with Marked Window:"
  "Mod4+1-0:Switch Workspace:"
  "Shift+Mod4+1-0:Move to Workspace:"
  "Mod4+Slash:Show Keybinds:"
  "XF86AudioPlay:Play/Pause:/home/magnus/GNUstep/scripts/controls.sh play_pause"
  "XF86AudioNext:Next Track:/home/magnus/GNUstep/scripts/controls.sh next_track"
  "XF86AudioPrev:Prev Track:/home/magnus/GNUstep/scripts/controls.sh prev_track"
  "XF86AudioRaiseVolume:Volume Up:/home/magnus/GNUstep/scripts/controls.sh volume_up"
  "XF86AudioLowerVolume:Volume Down:/home/magnus/GNUstep/scripts/controls.sh volume_down"
  "XF86AudioMute:Mute:/home/magnus/GNUstep/scripts/controls.sh volume_mute"
  "XF86MonBrightnessUp:Brightness Up:/home/magnus/GNUstep/scripts/controls.sh brightness_up"
  "XF86MonBrightnessDown:Brightness Down:/home/magnus/GNUstep/scripts/controls.sh brightness_down"
)

ROFI_MENU=""
for ENTRY in "${KEYBINDS[@]}"; do
  KEY="${ENTRY%%:*}"
  REST="${ENTRY#*:}"
  DESC="${REST%:*}"
  # Join with \n between entries (no trailing newline => no phantom empty row).
  ROFI_MENU="${ROFI_MENU:+${ROFI_MENU}\n}${KEY}  →  ${DESC}"
done

# NOTE: do NOT pass -markup-rows to rofi — several entries contain a literal
# "<key>" placeholder (Mark Window etc.) which rofi would parse as Pango markup
# (unknown tag), rendering those rows blank and breaking the exact match below.
SELECTED=$(echo -e "$ROFI_MENU" | rofi -dmenu -p "⌨ Keybinds" -theme-str 'window {width: 40%;} listview {lines: 20;}' -i)

if [ -n "$SELECTED" ]; then
  matched=false
  for ENTRY in "${KEYBINDS[@]}"; do
    KEY="${ENTRY%%:*}"
    REST="${ENTRY#*:}"
    DESC="${REST%:*}"
    CMD="${REST##*:}"
    DISPLAY_LINE="${KEY}  →  ${DESC}"
    if [ "$SELECTED" = "$DISPLAY_LINE" ]; then
      matched=true
      if [ -n "$CMD" ]; then
        eval "$CMD"
      else
        # Informational row (WM-native binding, no script bound): give
        # feedback instead of silently doing nothing.
        notify-send -u low "Keybinds" "$KEY — $DESC (handled by WindowMaker, no command)"
      fi
      break
    fi
  done
  if [ "$matched" != true ]; then
    notify-send -u low "Keybinds" "No matching keybind for: $SELECTED"
  fi
fi

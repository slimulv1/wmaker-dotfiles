#!/bin/bash

WAL_COLORS="$HOME/.cache/wal/colors.sh"
GTK_SETTINGS="$HOME/.config/gtk-3.0/settings.ini"
GTK_ICON_THEME_DARK="kora-pgrey"
GTK_ICON_THEME_LIGHT="kora"

is_dark() {
  hex=$1
  hex=${hex#"#"}
  r=$((16#${hex:0:2}))
  g=$((16#${hex:2:2}))
  b=$((16#${hex:4:2}))
  brightness=$(( (r*299 + g*587 + b*114) / 1000 ))
  [ "$brightness" -lt 128 ]
}

if [ -f "$WAL_COLORS" ]; then
  . "$WAL_COLORS"
  bg="${background:-$color0}"
  if is_dark "$bg"; then
    NEW_THEME="$GTK_ICON_THEME_DARK"
  else
    NEW_THEME="$GTK_ICON_THEME_LIGHT"
  fi
  CURRENT=$(grep 'gtk-icon-theme-name' "$GTK_SETTINGS" 2>/dev/null | cut -d= -f2)
  if [ "$CURRENT" != "$NEW_THEME" ]; then
    if grep -q 'gtk-icon-theme-name' "$GTK_SETTINGS" 2>/dev/null; then
      sed -i "s/gtk-icon-theme-name=.*/gtk-icon-theme-name=$NEW_THEME/" "$GTK_SETTINGS"
    else
      echo "gtk-icon-theme-name=$NEW_THEME" >> "$GTK_SETTINGS"
    fi
    killall -q pasystray 2>/dev/null
    while pgrep -u $UID -x pasystray >/dev/null 2>&1; do sleep 0.3; done
    pasystray &
  fi
fi

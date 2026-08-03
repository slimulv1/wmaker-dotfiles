#!/bin/bash
# Apply pywal colors to Kitty terminal

WAL_COLORS="$HOME/.cache/wal/colors.sh"
KITTY_CONF="$HOME/.config/kitty/kitty.conf"
KITTY_PYWAL="$HOME/.config/kitty/pywal.conf"

if [ ! -f "$WAL_COLORS" ]; then
  echo "No pywal colors found at $WAL_COLORS"
  exit 1
fi

. "$WAL_COLORS"

cat > "$KITTY_PYWAL" << EOF
# Pywal generated colors
foreground $foreground
background $background
cursor $cursor
selection_foreground $background
selection_background $foreground
color0 $color0
color1 $color1
color2 $color2
color3 $color3
color4 $color4
color5 $color5
color6 $color6
color7 $color7
color8 $color8
color9 $color9
color10 $color10
color11 $color11
color12 $color12
color13 $color13
color14 $color14
color15 $color15
EOF

grep -q '^include pywal.conf' "$KITTY_CONF" 2>/dev/null ||
  echo "include pywal.conf" >> "$KITTY_CONF"

# Live reload for running kitty instances. kitty watches kitty.conf and
# reloads the whole config (including pywal.conf) when it changes, so a
# touch is enough to push the new colors without a socket/restart.
touch "$KITTY_CONF"

# Best-effort: if remote control is enabled, also push colors directly.
if command -v kitty >/dev/null && kitty @ ls >/dev/null 2>&1; then
  kitty @ set-colors --all -c "$KITTY_PYWAL" 2>/dev/null || true
fi

echo "Kitty theme updated"

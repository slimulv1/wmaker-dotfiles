#!/bin/bash
# Apply pywal colors to Xterm via xrdb merge

WAL_COLORS="$HOME/.cache/wal/colors.sh"
XRES_TMP=$(mktemp /tmp/xresources-pywal-XXXXXX)

if [ ! -f "$WAL_COLORS" ]; then
  echo "No pywal colors found at $WAL_COLORS"
  exit 1
fi

. "$WAL_COLORS"

cat > "$XRES_TMP" << EOF
! Pywal generated Xterm colors
XTerm*foreground: $foreground
XTerm*background: $background
XTerm*cursorColor: $cursor
XTerm*borderColor: $background
XTerm*color0:  $color0
XTerm*color1:  $color1
XTerm*color2:  $color2
XTerm*color3:  $color3
XTerm*color4:  $color4
XTerm*color5:  $color5
XTerm*color6:  $color6
XTerm*color7:  $color7
XTerm*color8:  $color8
XTerm*color9:  $color9
XTerm*color10: $color10
XTerm*color11: $color11
XTerm*color12: $color12
XTerm*color13: $color13
XTerm*color14: $color14
XTerm*color15: $color15
! UXTerm is the UTF-8 variant of xterm; it needs its own class entries.
UXTerm*foreground: $foreground
UXTerm*background: $background
UXTerm*cursorColor: $cursor
UXTerm*borderColor: $background
UXTerm*color0:  $color0
UXTerm*color1:  $color1
UXTerm*color2:  $color2
UXTerm*color3:  $color3
UXTerm*color4:  $color4
UXTerm*color5:  $color5
UXTerm*color6:  $color6
UXTerm*color7:  $color7
UXTerm*color8:  $color8
UXTerm*color9:  $color9
UXTerm*color10: $color10
UXTerm*color11: $color11
UXTerm*color12: $color12
UXTerm*color13: $color13
UXTerm*color14: $color14
UXTerm*color15: $color15
EOF

if command -v xrdb >/dev/null; then
  xrdb -merge "$XRES_TMP"
fi

rm -f "$XRES_TMP"
echo "Xterm colors updated"

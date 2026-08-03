#!/bin/bash

CONKY_DIR="$HOME/.conky/Gotham"
WAL_COLORS="$HOME/.cache/wal/colors.sh"

if [ -f "$WAL_COLORS" ]; then
  . "$WAL_COLORS"
  FG=${foreground#'#'}
  if [ -f "$HOME/.cache/wal/accents" ]; then
    . "$HOME/.cache/wal/accents"
    C4=${accent#'#'}
  else
    C4=${color4#'#'}
  fi
else
  FG="c3c1c1"
  C4="FD2D6B"
fi

mkdir -p "$CONKY_DIR"

CONKY_FILE="$CONKY_DIR/Gotham"
CONKY_CHECKSUM="$HOME/.cache/wal/conky_checksum"
NEW_CHECKSUM=$(echo "$FG$C4" | md5sum 2>/dev/null | cut -d' ' -f1)

[ -f "$CONKY_CHECKSUM" ] && OLD_CHECKSUM=$(cat "$CONKY_CHECKSUM")
[ "$NEW_CHECKSUM" = "$OLD_CHECKSUM" ] && [ -f "$CONKY_FILE" ] && exit 0

echo "$NEW_CHECKSUM" > "$CONKY_CHECKSUM"

cat > "$CONKY_FILE" << EOF
use_xft yes
xftfont 123:size=8
xftalpha 0.1
update_interval 1
total_run_times 0

own_window yes
own_window_type desktop
own_window_transparent no
own_window_hints undecorated,below,sticky,skip_taskbar,skip_pager
own_window_argb_visual yes
own_window_argb_value 0

double_buffer yes
draw_shades no
draw_outline no
draw_borders no
draw_graph_borders no
default_color $FG
default_shade_color red
default_outline_color green
alignment bottom_right
gap_x 75
gap_y 10
no_buffers yes
uppercase no
cpu_avg_samples 2
net_avg_samples 1
override_utf8_locale yes
use_spacer none

minimum_size 300 220
TEXT
\${voffset 10}\${color $FG}\${font CaskaydiaCove Nerd Font:pixelsize=120}\${time %H:%M}\${font}\${voffset -84}\${offset 10}\${color $C4}\${font CaskaydiaCove Nerd Font:pixelsize=42}\${time %d} \${voffset -15}\${color $FG}\${font CaskaydiaCove Nerd Font:pixelsize=22}\${time  %B} \${time %Y}\${font}\${voffset 24}\${font CaskaydiaCove Nerd Font:pixelsize=58}\${offset -148}\${time %A}\${font}
\${voffset 1}\${offset 12}\${font CaskaydiaCove Nerd Font:pixelsize=12}\${color $C4}HD \${offset 9}\$color\${fs_free /} / \${fs_size /}\${offset 30}\${color $C4}RAM \${offset 9}\$color\$mem / \$memmax\${offset 30}\${color $C4}CPU \${offset 9}\$color\${cpu cpu0}%
EOF

killall conky 2>/dev/null
while pgrep -u $UID -x conky >/dev/null 2>&1; do sleep 0.3; done
conky -c "$CONKY_DIR/Gotham" &

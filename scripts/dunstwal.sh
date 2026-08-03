#!/bin/bash
#      _                 _                 _ 
#   __| |_   _ _ __  ___| |___      ____ _| |
#  / _` | | | | '_ \/ __| __\ \ /\ / / _` | |
# | (_| | |_| | | | \__ \ |_ \ V  V / (_| | |
#  \__,_|\__,_|_| |_|___/\__| \_/\_/ \__,_|_|
# Author: Kwest Ambani
# Created: 02.08.19
# get pywal colors
DUNSTRC="$HOME/.config/dunst/dunstrc"
cp "$DUNSTRC" "$DUNSTRC.bak" 2>/dev/null

kolor00=$(sed -n 1p ~/.cache/wal/colors)
if [ -f "$HOME/.cache/wal/accents" ]; then
  . "$HOME/.cache/wal/accents"
  kolor04="$accent"
else
  kolor04=$(sed -n 5p ~/.cache/wal/colors)
fi

sed -i "/^\[colors\]/,/^\[/{s/^[[:space:]]*background = .*/	background = \"$kolor00\"/}" "$DUNSTRC"
sed -i "/^\[colors\]/,/^\[/{s/^[[:space:]]*foreground = .*/	foreground = \"$kolor04\"/}" "$DUNSTRC"
sed -i "/^\[urgency_critical\]/,/^\[/{s/^[[:space:]]*frame_color = .*/	frame_color = \"$kolor04\"/}" "$DUNSTRC"

killall dunst 2>/dev/null
while pgrep -u $UID -x dunst >/dev/null 2>&1; do sleep 0.1; done
dunst &
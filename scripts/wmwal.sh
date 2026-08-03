#!/bin/sh
. "$HOME/.cache/wal/colors.sh"
if [ -f "$HOME/.cache/wal/accents" ]; then
  . "$HOME/.cache/wal/accents"
else
  accent="${accent:-$color4}"
  accent_dim="${accent_dim:-$color5}"
fi
echo "{
  WindowTitleFont = \"CaskaydiaCove Nerd Font:bold:pixelsize=12\";
  MenuTitleFont = \"CaskaydiaCove Nerd Font:bold:pixelsize=12\";
  MenuTextFont = \"CaskaydiaCove Nerd Font:pixelsize=12\";
  IconTitleFont = \"CaskaydiaCove Nerd Font:pixelsize=9\";
  ClipTitleFont = \"CaskaydiaCove Nerd Font:bold:pixelsize=12\";
  LargeDisplayFont = \"CaskaydiaCove Nerd Font:pixelsize=24\";
  TitleJustify = left;
  HighlightColor = \"${color0}\";
  HighlightTextColor = \"${color10}\";
  ClipTitleColor = \"${color0}\";
  CClipTitleColor = gray20;
  FTitleColor = \"${color0}\";
  PTitleColor = \"${color7}\";
  UTitleColor = \"${color7}\";
  FTitleBack = (solid, \"${accent}\");
  PTitleBack = (solid, \"${accent_dim}\");
  UTitleBack = (solid, \"${accent_dim}\");
  ResizebarBack = (solid, \"${accent_dim}\");
  MenuTitleColor = \"${color0}\";
  MenuTextColor = \"${color7}\";
  MenuDisabledColor = gray40;
  MenuTitleBack = (solid, \"${accent}\");
  MenuTextBack = (solid, \"${accent_dim}\");
  IconBack = (solid, \"${accent}\");
  IconTitleColor = \"${color10}\";
  IconTitleBack = \"${color0}\";
  MenuStyle = flat;
}
 " >$HOME/GNUstep/Library/WindowMaker/Styles/Wal.style
# Set background live AND persist to config (wmsetbg does both)
CBG=${color0#'#'}
wmsetbg -u -a "$wallpaper" -b "$CBG"
setstyle $HOME/GNUstep/Library/WindowMaker/Styles/Wal.style
$HOME/GNUstep/scripts/set-icon-theme.sh

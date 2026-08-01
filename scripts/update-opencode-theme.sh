#!/bin/bash
# Regenerate opencode theme from current pywal colors

WAL_COLORS="$HOME/.cache/wal/colors"
THEME_DIR="$HOME/.config/opencode/themes"
THEME_FILE="$THEME_DIR/pywal.json"
TUI_CONFIG="$HOME/.config/opencode/tui.json"

if [ ! -f "$WAL_COLORS" ]; then
  echo "No pywal colors found. Run 'wal -i <image>' first."
  exit 1
fi

mapfile -t colors < "$WAL_COLORS"

bg="${colors[0]}"
fg="${colors[7]}"
c0="${colors[0]}" c1="${colors[1]}" c2="${colors[2]}" c3="${colors[3]}"
c4="${colors[4]}" c5="${colors[5]}" c6="${colors[6]}" c7="${colors[7]}"
c8="${colors[8]}" c9="${colors[9]}" c10="${colors[10]}" c11="${colors[11]}"
c12="${colors[12]}" c13="${colors[13]}" c14="${colors[14]}" c15="${colors[15]}"

mkdir -p "$THEME_DIR"

cat > "$THEME_FILE" << EOF
{
  "\$schema": "https://opencode.ai/theme.json",
  "defs": {
    "walbg": "${bg}",
    "walfg": "${fg}",
    "wal0": "${c0}", "wal1": "${c1}", "wal2": "${c2}", "wal3": "${c3}",
    "wal4": "${c4}", "wal5": "${c5}", "wal6": "${c6}", "wal7": "${c7}",
    "wal8": "${c8}", "wal9": "${c9}", "wal10": "${c10}", "wal11": "${c11}",
    "wal12": "${c12}", "wal13": "${c13}", "wal14": "${c14}", "wal15": "${c15}"
  },
  "theme": {
    "primary": { "dark": "wal6", "light": "wal4" },
    "secondary": { "dark": "wal12", "light": "wal12" },
    "accent": { "dark": "wal5", "light": "wal5" },
    "error": { "dark": "wal1", "light": "wal1" },
    "warning": { "dark": "wal3", "light": "wal3" },
    "success": { "dark": "wal2", "light": "wal2" },
    "info": { "dark": "wal6", "light": "wal4" },
    "text": { "dark": "walfg", "light": "walbg" },
    "textMuted": { "dark": "wal8", "light": "wal8" },
    "background": { "dark": "walbg", "light": "wal7" },
    "backgroundPanel": { "dark": "walbg", "light": "wal7" },
    "backgroundElement": { "dark": "wal0", "light": "wal7" },
    "border": { "dark": "wal8", "light": "wal8" },
    "borderActive": { "dark": "wal6", "light": "wal6" },
    "borderSubtle": { "dark": "wal0", "light": "wal8" },
    "diffAdded": { "dark": "wal2", "light": "wal2" },
    "diffRemoved": { "dark": "wal1", "light": "wal1" },
    "diffContext": { "dark": "wal8", "light": "wal8" },
    "diffHunkHeader": { "dark": "wal8", "light": "wal8" },
    "diffHighlightAdded": { "dark": "wal10", "light": "wal10" },
    "diffHighlightRemoved": { "dark": "wal9", "light": "wal9" },
    "diffAddedBg": { "dark": "wal0", "light": "wal7" },
    "diffRemovedBg": { "dark": "wal0", "light": "wal7" },
    "diffContextBg": { "dark": "wal0", "light": "wal7" },
    "diffLineNumber": { "dark": "wal8", "light": "wal8" },
    "diffAddedLineNumberBg": { "dark": "wal0", "light": "wal7" },
    "diffRemovedLineNumberBg": { "dark": "wal0", "light": "wal7" },
    "markdownText": { "dark": "walfg", "light": "walbg" },
    "markdownHeading": { "dark": "wal6", "light": "wal4" },
    "markdownLink": { "dark": "wal12", "light": "wal12" },
    "markdownLinkText": { "dark": "wal5", "light": "wal5" },
    "markdownCode": { "dark": "wal2", "light": "wal2" },
    "markdownBlockQuote": { "dark": "wal8", "light": "wal8" },
    "markdownEmph": { "dark": "wal3", "light": "wal3" },
    "markdownStrong": { "dark": "wal5", "light": "wal5" },
    "markdownHorizontalRule": { "dark": "wal8", "light": "wal8" },
    "markdownListItem": { "dark": "wal6", "light": "wal4" },
    "markdownListEnumeration": { "dark": "wal5", "light": "wal5" },
    "markdownImage": { "dark": "wal12", "light": "wal12" },
    "markdownImageText": { "dark": "wal5", "light": "wal5" },
    "markdownCodeBlock": { "dark": "walfg", "light": "walbg" },
    "syntaxComment": { "dark": "wal8", "light": "wal8" },
    "syntaxKeyword": { "dark": "wal12", "light": "wal12" },
    "syntaxFunction": { "dark": "wal6", "light": "wal6" },
    "syntaxVariable": { "dark": "wal5", "light": "wal5" },
    "syntaxString": { "dark": "wal2", "light": "wal2" },
    "syntaxNumber": { "dark": "wal13", "light": "wal13" },
    "syntaxType": { "dark": "wal5", "light": "wal5" },
    "syntaxOperator": { "dark": "wal12", "light": "wal12" },
    "syntaxPunctuation": { "dark": "walfg", "light": "walbg" }
  }
}
EOF

chmod 644 "$THEME_FILE"

# Ensure tui.json activates the pywal theme
if [ ! -f "$TUI_CONFIG" ]; then
  echo '{ "$schema": "https://opencode.ai/tui.json", "theme": "pywal" }' > "$TUI_CONFIG"
  TUI_CREATED=1
elif command -v jq &>/dev/null; then
  jq '.theme = "pywal"' "$TUI_CONFIG" > "${TUI_CONFIG}.tmp" && mv "${TUI_CONFIG}.tmp" "$TUI_CONFIG"
elif grep -q '"theme"[[:space:]]*:[[:space:]]*"pywal"' "$TUI_CONFIG" 2>/dev/null; then
  : # already set, nothing to do
else
  sed -i 's/"theme"[[:space:]]*:[[:space:]]*"[^"]*"/"theme": "pywal"/' "$TUI_CONFIG"
fi

notify-send -u low "OpenCode: Theme" \
  "Theme file updated. Run /theme in opencode and select 'pywal' to apply.${TUI_CREATED:+ (tui.json created)}"

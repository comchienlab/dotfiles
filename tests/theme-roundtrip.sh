#!/usr/bin/env bash
# theme-roundtrip: change tokens in a throwaway host override, re-render, and
# check that every app's generated file picks up the new value (R1: one edit
# in theme/palette.toml reaches everything). Writes only under a temp dir.
set -euo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/theme-roundtrip.XXXXXX")
trap 'trash "$tmp" 2>/dev/null || true' EXIT
cp -R "$repo/theme" "$repo/hosts" "$repo/bin" "$tmp/"
cat > "$tmp/hosts/roundtrip.toml" <<'TOML'
[raw.color]
bocchi = "#123456"      # the accent source: every alias of it must follow
[font]
title = "Roundtrip Serif"
[font.size]
tab = "{size.giant}"
[cursor]
theme = "RoundtripCursor"
[surface.terminal]
tabSelected = { base = "#abcdef", alpha = 0.33 }
TOML
python3 -I "$tmp/bin/theme-sync" --host roundtrip --out "$tmp/out" >/dev/null
o="$tmp/out/config"
fail=0
expect() { # file pattern label
  if grep -qiF -- "$2" "$o/$1"; then echo "ok    $1: $3"; else echo "FAIL  $1: $3 (no '$2')"; fail=1; fi
}
expect hypr/palette.conf          123456              "accent"
expect quickshell/palette.json    123456              "accent"
expect gtk-3.0/palette.css        123456              "accent"
expect gtk-4.0/palette.css        123456              "accent"
expect gtk-3.0/palette.css        "alpha(#123456, 0.14)" "wash.accent follows the raw colour"
expect quickshell/palette.json    "Roundtrip Serif"   "font.title"
expect hypr/palette.conf          "Roundtrip Serif"   "font.title"
expect ghostty/custom.css         "Roundtrip Serif"   "font.title"
expect ghostty/custom.css         "221px"             "font.size.tab"
expect ghostty/custom.css         "alpha(#abcdef, 0.33)" "surface.terminal.tabSelected"
expect icons/default/index.theme  "Inherits=RoundtripCursor" "cursor.theme"
expect x11/Xresources             "RoundtripCursor"   "cursor.theme"
expect hypr/palette.conf          "RoundtripCursor"   "cursor.theme"
# nothing generated may still carry the old accent
old=$(python3 -I "$repo/bin/theme-sync" --list | awk -F'= ' '$1=="raw.color.bocchi "{print substr($2,2,6)}')
if [ -n "$old" ] && grep -rliF -- "$old" "$o" >/dev/null; then
  echo "FAIL  old accent #$old still in: $(grep -rliF -- "$old" "$o" | tr '\n' ' ')"; fail=1
else echo "ok    old accent #$old gone"; fi
if [ "$fail" = 0 ]; then echo "theme-roundtrip: PASS"; else echo "theme-roundtrip: FAIL"; exit 1; fi

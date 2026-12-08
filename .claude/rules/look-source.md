---
paths: ["config/**", "theme/**", "hosts/**"]
---

# Desktop look: one source
- Every colour, font, size, glyph, spacing, radius, motion and cursor value for hypr, hyprlock, hyprpaper, quickshell, ghostty, gtk, fontconfig and the cursor lives in `theme/palette.toml`. Naming and group rules: `theme/DESIGN.md`.
- `~/.config/{hypr,quickshell,ghostty,gtk-3.0,gtk-4.0,fontconfig}` are symlinks into `~/Lab/dotfiles/config/`: editing them edits the repo.
- To change the look: edit the token (or add one to the right group), then run `bin/theme-sync --reload`. Never write a literal hex, font name, px size or glyph in a consumer file: use `$vars` (hypr), `Theme.*` (quickshell) or the generated palette files.
- Generated files are overwritten on every sync (palette.conf/json/css, 60-palette.conf, Xresources, ghostty custom.css and tab-*.svg, gtk settings.ini, icons index.theme): edit the template in `theme/templates/` instead.
- A value for one machine only goes in `hosts/<hostname>.toml`.
- Check after a change: `bin/theme-sync --validate`, `Hyprland --verify-config`, `bash tests/theme-roundtrip.sh`, quickshell log clean.
- The repo is public: run `tests/privacy-scan.sh --staged` before a commit; fonts, wallpapers and cursors are referenced, never committed.

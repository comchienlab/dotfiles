# DESIGN.md

The rules behind the desktop look: when and why to use each token.
`theme/palette.toml` is normative. It holds every value; this file holds none.
If this file and the palette disagree, the palette wins and this file needs a fix.

## Overview

- Mood: a dark, quiet desktop with one soft pink accent, frosted glass with retro pixel grain, and square windows.
- Density: small pixel type, tight spacing, thin lines. The chrome stays out of the way of the work.
- The one-line rule: every colour, font, size and timing comes from a palette token, never from a literal.
- Scope: Hyprland (compositor, hyprlock), quickshell (bar, popups, notifications, polkit), Ghostty, GTK, fontconfig and the cursor.

## Tokens

- Source: `theme/palette.toml`, merged with `hosts/<hostname>.toml` for machine values such as `wallpaper.*`.
- Two layers. `raw.*` names a swatch or a family by what it is. Everything else names a role and aliases a raw value with `{group.token}`.
- Use semantic tokens in apps. Point at `raw.*` only from inside the palette, to define a role.
- A colour with alpha is a base plus an alpha in the palette. Do not bake alpha into a new raw swatch.
- Sizes are unitless. Each target adds its own unit (px in quickshell and GTK CSS, pt in hyprlock, Ghostty and gsettings). The step name is shared; the rendered size is not.
- `bin/theme-sync` renders the palette into each app's generated fragment:
  - Hyprland: `config/hypr/palette.conf` (`$vars`, dots become underscores).
  - quickshell: `config/quickshell/palette.json`, read by `Theme.qml` as `Theme.<camelCase>`.
  - Ghostty: `config/ghostty/palette.conf`, plus `custom.css` and the tab SVGs from `theme/templates/ghostty/`.
  - GTK: `palette.css` (`@define-color`) and `settings.ini` from `theme/templates/gtk/`.
  - Fontconfig `60-palette.conf`, X11 `Xresources`, and the icon `index.theme` (cursor) from `theme/templates/icons/`.
- Generated files are gitignored. Never edit them by hand: the next sync overwrites them.
- Templates take `{token.path}` and `{env.HOME}`. Nothing else is substituted.
- `bin/theme-sync --list` prints every token path with its value. `--validate` checks that every alias resolves.

## Colors

- One accent budget: `color.accent` (Bocchi pink). Use it for the one thing that matters on a surface: the selected item, the live value, the motto.
- Accent helpers: `color.wash.accent` fills behind an accent control, `color.wash.accentHot` for its hover, and `color.line.accent` as its hairline.
- Text tiers, from loud to quiet:
  - `color.text.primary`: the focal text (titles, the clock).
  - `color.text.secondary`: values and body text.
  - `color.text.muted`: meta, labels, dates.
  - `color.text.faint`: idle or placeholder text.
- Pick the tier by importance, not by taste. A surface usually needs two tiers, rarely all four.
- States: `color.danger` (with `color.wash.danger`) for errors and destructive actions; `color.warn` for caution, such as caps lock.
- Scoped colour sets are not a second accent:
  - `color.neon.*` is the focus gradient: the active window border, the neon bolts and the Ghostty tab marks. It means "focus". The one other use is the lock-screen password dots (`hyprland.lock.dots`).
  - `color.quota.*` is the usage ramp for the quota card only.
  - `color.terminal.*` is Ghostty chrome. Terminal colours themselves stay at Ghostty's defaults.

## Material

- Three materials, picked by how a surface is read:
  - The bar is flat `surface.bar`: always on screen, so always readable, with no glass effect.
  - Floating cards (popups, polkit, the media and quota cards) are `surface.tint.card` plus the DitherGlass layers.
  - Toasts use the same glass layers over the denser `surface.tint.toast`, so they read at a glance over any app.
- DitherGlass layers, in order: backdrop blur (`hyprland.blur.*`), tint, a diagonal sheen from `surface.glass.sheen` through `surface.glass.clear` to `surface.glass.shade`, Bayer dither dots in `surface.glass.dither`, and a lit rim `surface.glass.rim` on the top and left edges only.
- Edges: `surface.line` borders a card, `surface.hair` divides inside it, `surface.raised` lifts a row or a chip.
- `surface.scrim` dims what sits behind a modal.
- No drop shadows (`hyprland.shadow.enabled`). Depth comes from blur, tint and the rim.
- `hyprland.ignoreAlpha` lets blur skip the clear parts of quickshell layers.
- Ghostty has its own glass: `surface.terminal.opacity` and `surface.terminal.blur`. Its tab bar blends into the terminal through `surface.terminal.*`.
- The lock screen blurs the lock wallpaper with `hyprland.lock.*`.

## Typography

- Four font roles, one face each:
  - `font.sans`: GTK UI and documents (`font.ui`, `font.document`).
  - `font.pixel`: bar, menus, notification bodies, the lock field and the terminal.
  - `font.code`: monospace for code (`font.mono`).
  - `font.serif`: human sentences. `font.title` sets it as Medium italic (`font.weight.title`) for titles, Ghostty tabs and lock hints. `font.motto` is the same face for the hyprlock motto.
- Display faces are the only exceptions: `font.clock` for the bar clock and `font.lockClock` for the lock clock.
- Icon faces: `font.icon` (Regular) in the bar, `font.iconFill` to mark something live, `font.iconLight` in the big menu.
- One type scale, `size.*`. Every font size is a step on it. Name the use in `font.size.*` and alias a step; do not add a size between steps.
- The pixel face looks sharp only on its grid. Keep it on `font.size.bar` and the other steps already in use for it.
- Pair the faces: pixel for data and controls, serif italic for words a person would say.
- Use weight sparingly. Contrast comes from the face and the text tier, not from bold.

## Voice & Content

- Chrome text is English and lowercase: bar labels, popup headings, polkit, lock placeholders and error lines.
- The hyprlock motto is exempt. It keeps its own language and casing, and it is never translated.
- Keep it short: one or two words for a label, one short clause for a hint or an error.
- Say what happened, not how the code saw it. No stack traces and no exclamation marks in chrome.
- Prefer a glyph over a word when the glyph is clear, as in the media controls.

## Layout

- A grid of `space.grid`. Padding inside cards is `space.pad`. Bar height is `space.barH`.
- Corners: windows stay square (`space.rounding`). Cards and the lock field use `space.radius`. Tracks and chips use `space.radiusTrack`. Sparkline bars use `space.radiusTick`.
- Window gaps are `space.gapsIn` and `space.gapsOut`. The window border is `space.border`.
- The active border is the neon gradient `hyprland.border.active` at `hyprland.border.angle`; an idle window gets `hyprland.border.inactive`.
- The lock field takes its size from `hyprland.lock.fieldW` and `hyprland.lock.fieldH`.

## Motion

- Fast ease-out, no overshoot. Motion confirms an action; it is never decoration.
- `motion.quick`: hovers and colour changes, including the Ghostty tab transition.
- `motion.settle`: things that move into place, such as a popup.
- `motion.spin` and `motion.blink` are loops (the refresh spinner, the text cursor). They may be slower because they repeat.
- Windows animate with `motion.bezier` at `motion.window` and `motion.windowOut`, popping in from `motion.popin`.
- Shell motion stays at `motion.quick` or `motion.settle`. A slower shell transition needs a new token and a reason.

## Icons & Cursor

- Icons are Phosphor glyphs. The glyph map is `icon.glyph.*`; quickshell reads it as `Theme.glyph.<name>`.
- Add a glyph to the map before you use it. Never paste a codepoint into a config.
- Glyph names describe the shape (`icon.glyph.play`). A few name the place they are used today (`icon.glyph.authBadge`, `icon.glyph.key`).
- Glyph size is `icon.size`. The neon bolt height is `icon.bolt`.
- The cursor is `cursor.theme` at `cursor.size`, written to the icons `index.theme`, `Xresources` and the Hyprland `$vars`.
- Assets are referenced, not committed: this is a public repo. Fonts, the cursor theme and wallpapers are listed in `theme/assets.toml`, and `bin/assets-check` reports what is missing.
- Wallpaper paths live only in `hosts/<hostname>.toml` (`wallpaper.desktop`, `wallpaper.lock`).

## Components

- Bar (quickshell): `surface.bar`, `font.bar` at `font.size.bar`, `font.clock` at `font.size.barClock`, `font.icon` at `icon.size`, height `space.barH`. The accent marks the live item only.
- Popups and cards (quickshell): `surface.tint.card`, DitherGlass, `surface.line` border, `space.radius`, `font.title` headings, `surface.raised` behind tracks and buttons.
- Notifications: `surface.tint.toast`, `font.title` at `font.size.notifTitle`, `font.notifBody` at `font.size.notifBody`.
- Polkit dialog: card material over `surface.scrim`, text in `font.menu`, `font.size.dialogTitle`, `font.size.dialogBody`, `font.size.dialogMeta`, `icon.glyph.authBadge` at `font.size.dialogBadge`, errors in `color.danger` with `icon.glyph.warning`.
- Power menu: `surface.scrim` behind it, `font.iconLight` glyphs at `font.size.menuIcon`, labels in `font.menu` at `font.size.menuLabel`.
- Quota card: `color.quota.*` bands, provider names at `font.size.barPlus`.
- Hyprlock: `hyprland.lock.*` for blur, clock, date, field, check, fail, caps lock and dots; `font.lockClock`, `font.lockText`, `font.motto` in `color.accent`.
- Ghostty: `font.terminal` at `font.size.terminal`, tab bar from `surface.terminal.*` and `font.title` at `font.size.tab`, split outline `color.terminal.split`, neon tab marks.
- GTK: `font.ui`, `font.document`, `font.mono` and their `font.size.*` roles; colours as `@group_token` from `palette.css`.
- Hyprland: `hyprland.background`, `hyprland.border.*`, `hyprland.blur.*`, gaps and border from `space.*`.

## Do's and Don'ts

- Do give the accent to one thing per surface. Don't colour two things pink on one card: the eye then has no single place to land.
- Do pick a text tier for importance. Don't invent a new grey: four tiers already cover focal, value, meta and idle.
- Do use card glass for floating surfaces. Don't put glass on the bar: it is always on screen and must stay readable over any wallpaper.
- Do keep windows square. Don't round windows to match cards: square windows are part of the look, and card corners stay small to sit beside them.
- Do write chrome in lowercase English. Don't touch the motto: it is the one personal line and is exempt on purpose.
- Do use `font.title` for sentences a person would say. Don't set data in the serif: numbers and controls read better in the pixel face.
- Do use a step from `size.*`. Don't add an off-scale size: the pixel face blurs off its grid and the scale stops being one scale.
- Do use `motion.quick` or `motion.settle`. Don't add a bounce or a long fade: the shell should feel instant.
- Do add a glyph to `icon.glyph.*`. Don't paste a codepoint into a config: it is invisible in review and cannot be renamed.
- Do reference assets in `theme/assets.toml`. Don't commit fonts, cursors or wallpapers: the repo is public and licences differ.
- Do keep machine paths in `hosts/<hostname>.toml`. Don't put a home path in `palette.toml`: it would leak into every machine and into the public repo.
- Do change a value in `palette.toml`. Don't edit a generated file: `bin/theme-sync` overwrites it.

## Adding a new component or app

Recipe:

1. Name the roles the component needs (surface, text tier, font role, size, motion, glyphs). Reuse existing tokens first.
2. Add only the missing tokens to `theme/palette.toml`. A new role aliases an existing raw value or scale step; a new raw value needs a reason in a comment.
3. Consume the tokens:
   - If the app already reads a generated fragment (Hyprland `$vars`, `Theme.<camelCase>`, Ghostty `palette.conf`, GTK `@group_token`), use that.
   - If not, add a render target to `bin/theme-sync`, or add a template under `theme/templates/` with `{token.path}` placeholders, and gitignore the output.
4. Link the config dir with `bin/link.sh` if it is new.
5. Apply it live with `bin/theme-sync`. Add `--reload` for Hyprland and Ghostty, and `--apply-system` for GTK fonts and the cursor.

How each app picks up a change:

- Hyprland auto-reloads only when a file changes in place. `bin/theme-sync` writes in place for that reason; never switch it to write-then-rename.
- Ghostty needs `--reload` (it sends SIGUSR2).
- quickshell watches `palette.json` and updates live. A half-written file keeps the last good palette.
- GTK fonts and the cursor go through gsettings, so they need `--apply-system`.

Checklist:

- [ ] New tokens are in `theme/palette.toml`, or in `hosts/<hostname>.toml` if they are machine paths.
- [ ] No literal hex, font name or size in any source config. Only generated fragments hold values.
- [ ] Glyphs come from `icon.glyph.*`; motion from `motion.*`.
- [ ] Chrome text is lowercase English.
- [ ] New fonts, cursors or images are listed in `theme/assets.toml` and pass `bin/assets-check`.
- [ ] `bin/theme-sync --validate` passes.
- [ ] `tests/theme-roundtrip.sh` passes; extend it when you add a target.
- [ ] `tests/privacy-scan.sh` passes.
- [ ] Checked live: the app reloads, the look matches, and nothing falls back to defaults.

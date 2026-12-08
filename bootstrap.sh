#!/usr/bin/env bash
# bootstrap.sh — rebuild the desktop layer on a fresh Ubuntu machine.
# Steps (each idempotent, each skipped with a message when already done):
#   apt-sources packages fonts link theme units gsettings final
# Usage: bootstrap.sh [--dry-run] [--no-gui] [--skip-link] [--with-starship] [--only STEP]
#   --dry-run        print actions only, change nothing
#   --no-gui         skip steps that need a session (gsettings, reloads, systemctl --user)
#   --skip-link      skip the link step (bin/link.sh)
#   --with-starship  print the official starship install command (curl|sh is never run)
#   --only STEP      run just one step
# Env: SUDO (default "sudo") prefixes every privileged command.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SUDO="${SUDO-sudo}"
DRY=0 NO_GUI=0 SKIP_LINK=0 WITH_STARSHIP=0 ONLY=""
APT_DIRTY=0
STEPS=(apt-sources packages fonts link theme units gsettings final)

say()  { printf '==> %s\n' "$*"; }
skip() { printf '    skip: %s\n' "$*"; }
warn() { printf '    WARN: %s\n' "$*" >&2; }
die()  { printf 'bootstrap: %s\n' "$*" >&2; exit 1; }

usage() { sed -n '2,12p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; }

# run CMD...: print in dry-run, execute otherwise
run() {
  if (( DRY )); then printf '    + %s\n' "$*"; return 0; fi
  "$@"
}
# priv CMD...: run through $SUDO (empty SUDO = run directly)
priv() {
  if [[ -n "$SUDO" ]]; then run "$SUDO" "$@"; else run "$@"; fi
}
# write_root PATH: stdin -> root-owned file (mode 644)
write_root() {
  local path="$1" content
  content="$(cat)"
  if (( DRY )); then printf '    + write %s (%d lines)\n' "$path" "$(wc -l <<<"$content")"; return 0; fi
  # shellcheck disable=SC2086
  printf '%s\n' "$content" | $SUDO tee "$path" >/dev/null
  $SUDO chmod 644 "$path"
}

have()      { command -v "$1" >/dev/null 2>&1; }
pkg_ok()    { local s; s="$(dpkg-query -W -f='${Status}' "$1" 2>/dev/null || true)"; [[ "$s" == *' ok installed' ]]; }
pkg_cand()  { local c; c="$(apt-cache policy "$1" 2>/dev/null | awk '/Candidate:/{print $2}')"; [[ -n "$c" && "$c" != "(none)" ]]; }
# shellcheck disable=SC1091
codename()  { . /etc/os-release; printf '%s' "${VERSION_CODENAME:-}"; }

# ---------------------------------------------------------------- 1. apt sources
step_apt_sources() {
  say "apt sources (duxlabs, ghostty-ubuntu, skwir, charm)"
  have apt-get || { skip "no apt-get: not a Debian/Ubuntu system"; return 0; }
  local cn; cn="$(codename)"

  # PPAs go through add-apt-repository (software-properties-common)
  local need_sp=0
  if ! have add-apt-repository; then need_sp=1; fi
  # quickshell comes from duxlabs/dux-repo (the old avengemedia/danklinux PPA is
  # deprecated upstream and points there)
  local ppa_dux=/etc/apt/sources.list.d/duxlabs-ubuntu-dux-repo-${cn}.sources
  local ppa_ghos=/etc/apt/sources.list.d/mkasberg-ubuntu-ghostty-ubuntu-${cn}.sources
  if [[ -e "$ppa_dux" && -e "$ppa_ghos" ]]; then
    skip "both PPAs present"
  else
    if (( need_sp )); then
      priv apt-get install -y software-properties-common
    fi
    if [[ -e "$ppa_dux" ]]; then skip "duxlabs PPA present"
    else priv add-apt-repository -y -n ppa:duxlabs/dux-repo; APT_DIRTY=1; fi
    if [[ -e "$ppa_ghos" ]]; then skip "ghostty-ubuntu PPA present"
    else priv add-apt-repository -y -n ppa:mkasberg/ghostty-ubuntu; APT_DIRTY=1; fi
  fi

  local pref=/etc/apt/preferences.d/ghostty-mkasberg.pref
  if grep -qs 'LP-PPA-duxlabs-dux-repo' "$pref"; then skip "$pref present"
  else
    write_root "$pref" <<'PREF'
# Managed by dotfiles bootstrap.sh.
# ghostty ships from the duxlabs PPA (and the old Dank Linux PPA) as well as ghostty-ubuntu.
# ghostty-ubuntu is the .deb linked from ghostty.org/docs/install/binary, so force it:
#   1001 -> always beats the 500s, even across a version downgrade
#   -1   -> duxlabs / danklinux never provide ghostty (fallback = ubuntu universe)
Package: ghostty
Pin: release o=LP-PPA-mkasberg-ghostty-ubuntu
Pin-Priority: 1001

Package: ghostty
Pin: release o=LP-PPA-duxlabs-dux-repo
Pin-Priority: -1

Package: ghostty
Pin: release o=LP-PPA-avengemedia-danklinux
Pin-Priority: -1
PREF
    APT_DIRTY=1
  fi

  # skwir: the vendor ships a repository package that installs source + key
  if pkg_ok skwir-repository || [[ -e /etc/apt/sources.list.d/skwir.sources ]]; then
    skip "skwir repository present"
  else
    local url=https://skwir.org/apt/own/skwir-repository-ubuntu.deb tmp
    if (( DRY )); then
      printf '    + curl -fsSL %s -> tmp.deb; %s apt-get install -y ./tmp.deb\n' "$url" "$SUDO"
    else
      tmp="$(mktemp -d)"
      curl -fsSL "$url" -o "$tmp/skwir-repository.deb"
      priv apt-get install -y "$tmp/skwir-repository.deb"
      rm -rf "$tmp"
    fi
    APT_DIRTY=1
  fi

  # charm (gum): deb822 source + dearmored key, same layout as the live machine
  if [[ -e /etc/apt/sources.list.d/charm.sources || -e /etc/apt/sources.list.d/charm.list ]]; then
    skip "charm repository present"
  else
    priv mkdir -p /etc/apt/keyrings
    if (( DRY )); then
      echo "    + curl -fsSL https://repo.charm.sh/apt/gpg.key | gpg --dearmor | $SUDO tee /etc/apt/keyrings/charm.gpg"
    else
      curl -fsSL https://repo.charm.sh/apt/gpg.key | gpg --dearmor | $SUDO tee /etc/apt/keyrings/charm.gpg >/dev/null
      $SUDO chmod 644 /etc/apt/keyrings/charm.gpg
    fi
    write_root /etc/apt/sources.list.d/charm.sources <<'CHARM'
Types: deb
URIs: https://repo.charm.sh/apt/
Suites: *
Components: *
Signed-By: /etc/apt/keyrings/charm.gpg
CHARM
    APT_DIRTY=1
  fi

  if (( APT_DIRTY )); then priv apt-get update; else skip "apt sources unchanged, no update needed"; fi
}

# ---------------------------------------------------------------- 2. packages
PKGS=(hyprland hyprlock hypridle hyprpaper quickshell ghostty fcitx5
  network-manager-gnome grim slurp wl-clipboard brightnessctl trash-cli
  pavucontrol x11-xserver-utils jq python3 gum skwir
  wireplumber fontconfig unzip curl libglib2.0-bin)
# never installed by this script (replaced stack): waybar wofi mako-notifier hyprpolkitagent hokum

step_packages() {
  say "packages"
  have apt-get || { skip "no apt-get"; return 0; }
  local p missing=() nocand=()
  for p in "${PKGS[@]}"; do
    if pkg_ok "$p"; then continue; fi
    if (( DRY )) || pkg_cand "$p"; then missing+=("$p"); else nocand+=("$p"); fi
  done
  (( ${#nocand[@]} == 0 )) || warn "no apt candidate on $(codename): ${nocand[*]}"
  if (( ${#missing[@]} == 0 )); then skip "all installable packages present"
  else priv apt-get install -y "${missing[@]}"; fi

  # ghostty is held at the PPA version, as on the live machine
  if pkg_ok ghostty || (( DRY )); then
    local held; held="$(apt-mark showhold 2>/dev/null || true)"
    if grep -qx ghostty <<<"$held"; then skip "ghostty already held"
    else priv apt-mark hold ghostty; fi
  fi

  if have starship; then skip "starship present"
  elif (( WITH_STARSHIP )); then
    say "starship is installed by a curl|sh script; run it yourself after reading it:"
    echo '    curl -fsSL https://starship.rs/install.sh | sh'
  else skip "starship missing (pass --with-starship to print the official install command)"
  fi
  skip "manual: lookapp and fcitx5-lotus come from local .deb files, install them yourself"
}

# ---------------------------------------------------------------- 3. fonts
GOOGLE_FONTS=("Literata" "Mona Sans" "IBM Plex Sans")
font_present() { local fams; fams="$(fc-list : family 2>/dev/null | tr ',' '\n' | sed 's/^ *//')"; grep -qxF "$1" <<<"$fams"; }

google_font() {
  local font="$1" slug lic matched="" tmp dir f n=0 files
  tmp="$(mktemp -d)"
  for slug in "$(tr -d ' _-' <<<"$font" | tr '[:upper:]' '[:lower:]')" "$(tr ' ' '-' <<<"$font" | tr '[:upper:]' '[:lower:]')"; do
    for lic in ofl ufl apache; do
      if curl -fsSL "https://raw.githubusercontent.com/google/fonts/main/$lic/$slug/METADATA.pb" -o "$tmp/meta" 2>/dev/null; then
        matched="$lic/$slug"; break 2
      fi
    done
  done
  [[ -n "$matched" ]] || { warn "no Google Fonts metadata for $font"; rm -rf "$tmp"; return 0; }
  mapfile -t files < <(sed -nE 's/.*filename:[[:space:]]*"([^"]+\.(ttf|otf))".*/\1/Ip' "$tmp/meta" | sort -u)
  dir="$HOME/.local/share/fonts/GoogleFonts/$font"
  mkdir -p "$dir"
  for f in "${files[@]}"; do
    if curl -gfsSL -o "$dir/$f" "https://raw.githubusercontent.com/google/fonts/main/$matched/$f" && [[ -s "$dir/$f" ]]; then
      n=$((n + 1))
    else rm -f "$dir/$f"; warn "failed: $f"; fi
  done
  rm -rf "$tmp"
  printf '    installed %s (%d files) -> %s\n' "$font" "$n" "$dir"
}

step_fonts() {
  say "fonts"
  # font-installer.sh is interactive (gum filter/choose), so the three Google
  # families are fetched here with the same URL pattern it uses.
  local font changed=0
  for font in "${GOOGLE_FONTS[@]}"; do
    if font_present "$font"; then skip "$font present"; continue; fi
    if (( DRY )); then printf '    + download %s from github.com/google/fonts -> ~/.local/share/fonts/GoogleFonts/\n' "$font"
    else google_font "$font"; changed=1; fi
  done
  if (( changed )); then run fc-cache -f "$HOME/.local/share/fonts"; else skip "fc-cache not needed"; fi
  if [[ -x "$ROOT/bin/assets-check" ]]; then
    say "custom fonts / assets (cannot be downloaded, listed if missing)"
    local out; out="$("$ROOT/bin/assets-check" || true)"
    grep MISSING <<<"$out" || skip "none missing"
  fi
}

# ---------------------------------------------------------------- 4. link
step_link() {
  say "link config dirs"
  if (( SKIP_LINK )); then skip "--skip-link"; return 0; fi
  if [[ ! -f "$ROOT/bin/link.sh" ]]; then skip "bin/link.sh not found"; return 0; fi
  if bash "$ROOT/bin/link.sh" --check >/dev/null 2>&1; then skip "config dirs already linked"; return 0; fi
  if (( DRY )); then run bash "$ROOT/bin/link.sh" --dry-run; else bash "$ROOT/bin/link.sh"; fi
}

# ---------------------------------------------------------------- 5. theme
step_theme() {
  say "theme-sync (render palette into config/)"
  local args=()
  (( DRY )) && args+=(--dry-run)
  (( NO_GUI )) || { (( DRY )) || args+=(--reload); }
  "$ROOT/bin/theme-sync" "${args[@]}" || warn "theme-sync failed"
}

# ---------------------------------------------------------------- 6. user units
PRIVATE_UNITS=(quaqua-daemon.service dev.mina.minad.service thismachine-daily.timer quaqua-backup.timer)
step_units() {
  say "systemd --user units"
  if (( NO_GUI )); then skip "--no-gui"; return 0; fi
  have systemctl || { skip "no systemctl"; return 0; }
  if [[ "$(systemctl --user show -p NeedDaemonReload --value app-com.mitchellh.ghostty.service 2>/dev/null)" == no ]]; then
    skip "user units already loaded"
  else run systemctl --user daemon-reload; fi
  local state; state="$(systemctl --user is-enabled hyprpolkitagent.service 2>/dev/null || true)"
  if [[ "$state" == masked ]]; then skip "hyprpolkitagent already masked"
  else run systemctl --user mask hyprpolkitagent.service; fi
  skip "manual (private, not enabled here): ${PRIVATE_UNITS[*]}"
}

# ---------------------------------------------------------------- 7. gsettings
step_gsettings() {
  say "gsettings (cursor + fonts via theme-sync --apply-system)"
  if (( NO_GUI )); then skip "--no-gui"; return 0; fi
  if (( DRY )); then
    local pending
    pending="$("$ROOT/bin/theme-sync" --apply-system --dry-run 2>/dev/null | grep '^would run: gsettings set' | while read -r _ _ _ _ schema key val; do
      [[ "$(gsettings get "$schema" "$key" 2>/dev/null | tr -d "'")" == "$val" ]] || echo "$key"; done)"
    if [[ -z "$pending" ]]; then skip "gsettings already match the palette"; else run "$ROOT/bin/theme-sync" --apply-system; fi
    return 0
  fi
  "$ROOT/bin/theme-sync" --apply-system || warn "theme-sync --apply-system failed"
}

# ---------------------------------------------------------------- 8. final
step_final() {
  say "assets summary"
  "$ROOT/bin/assets-check" || skip "some assets are missing (see above); custom fonts and wallpapers are manual"
  return 0
}

# ---------------------------------------------------------------- main
while (( $# )); do
  case "$1" in
    --dry-run) DRY=1 ;;
    --no-gui) NO_GUI=1 ;;
    --skip-link) SKIP_LINK=1 ;;
    --with-starship) WITH_STARSHIP=1 ;;
    --only) shift; ONLY="${1:-}"; [[ -n "$ONLY" ]] || die "--only needs a step" ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
  shift
done

if [[ -n "$ONLY" ]]; then
  ok=0; for s in "${STEPS[@]}"; do [[ "$s" == "$ONLY" ]] && ok=1; done
  (( ok )) || die "unknown step '$ONLY' (steps: ${STEPS[*]})"
fi
(( DRY )) && say "dry-run: nothing will be changed"

for s in "${STEPS[@]}"; do
  [[ -z "$ONLY" || "$ONLY" == "$s" ]] || continue
  "step_${s//-/_}"
done
say "done"

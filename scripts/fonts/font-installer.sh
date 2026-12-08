#!/usr/bin/env bash
# Font installer TUI (Charm gum): Google Fonts or Nerd Fonts → ~/.local/share/fonts
# Merged from googlefont-installer.sh + nerdfont-installer.sh (2026-12-07).
# Local .ttf/.otf files: use the zsh function fontin (~/.zshfn).
set -uo pipefail

die() { gum style --foreground 196 "❌ $*"; exit 1; }
bye() { gum style --foreground 245 "$*"; exit 0; }

# ========== 1. Dependencies ==========
if ! command -v gum &>/dev/null; then
  echo "🔧 Installing gum from Charm.sh APT repo..."
  if command -v apt-get &>/dev/null; then
    sudo mkdir -p /etc/apt/keyrings
    curl -fsSL https://repo.charm.sh/apt/gpg.key | sudo gpg --dearmor -o /etc/apt/keyrings/charm.gpg
    echo "deb [signed-by=/etc/apt/keyrings/charm.gpg] https://repo.charm.sh/apt/ * *" \
      | sudo tee /etc/apt/sources.list.d/charm.list >/dev/null
    sudo apt update && sudo apt install -y gum
  elif command -v brew &>/dev/null; then
    brew install gum
  else
    echo "❌ gum is required: https://github.com/charmbracelet/gum" >&2; exit 1
  fi
fi
for bin in curl unzip fc-cache; do command -v "$bin" &>/dev/null || die "$bin is required but not installed."; done

tmp=$(mktemp -d /tmp/font-installer.XXXXXX)
trap 'rm -rf "$tmp"' EXIT

finish() {
  gum spin --spinner line --title "🔄 Refreshing font cache..." -- fc-cache -f "$1"
  gum style --border rounded --padding 1 --foreground 46 "✅ Installed $2" "" "Destination: $1"
  fc-scan --format '  • %{family[0]} %{style[0]}\n' "$1" | sort -u
}

# ========== 2. Google Fonts ==========
install_google() {
  local list font slug lic matched="" sel="" dir url n=0 files
  list=$(gum spin --spinner dot --title "Fetching Google Fonts catalog..." -- \
    curl -fsSL "https://raw.githubusercontent.com/google/fonts/main/tags/all/families.csv" | cut -d, -f1 | sort -u)
  [[ -n "$list" ]] || die "Failed to fetch Google Fonts catalog."
  font=$(gum filter --placeholder "🔍 Search Google Fonts (Inter, Space Grotesk...)" <<<"$list") || true
  [[ -n "$font" ]] || bye "No font selected."

  for slug in "$(tr -d ' _-' <<<"$font" | tr '[:upper:]' '[:lower:]')" "$(tr ' ' '-' <<<"$font" | tr '[:upper:]' '[:lower:]')"; do
    for lic in ofl ufl apache; do
      if gum spin --spinner dot --title "🔍 Metadata $lic/$slug..." -- \
        curl -fsSL "https://raw.githubusercontent.com/google/fonts/main/$lic/$slug/METADATA.pb" -o "$tmp/meta"; then
        matched="$lic/$slug"; break 2
      fi
    done
  done
  [[ -n "$matched" ]] || die "Font metadata not found for '$font'."

  mapfile -t files < <(sed -nE 's/.*filename:\s*"([^"]+\.(ttf|otf))".*/\1/Ip' "$tmp/meta" | sort -u)
  (( ${#files[@]} )) || die "No TTF/OTF files found for '$font'."
  if (( ${#files[@]} == 1 )); then sel="${files[0]}"
  else sel=$(printf '%s\n' "${files[@]}" | gum choose --no-limit --selected="*" --header "📝 Select files (Space toggle, Enter confirm):") || true
  fi
  [[ -n "$sel" ]] || bye "No files selected."

  dir="$HOME/.local/share/fonts/GoogleFonts/$font"; mkdir -p "$dir"
  while read -r f; do
    url="https://raw.githubusercontent.com/google/fonts/main/$matched/$f"
    if gum spin --spinner dot --title "📦 $f" -- curl -gfsSL -o "$dir/$f" "$url" && [[ -s "$dir/$f" ]]; then ((n++))
    else gum style --foreground 196 "❌ Failed: $f"; rm -f "$dir/$f"; fi
  done <<<"$sel"
  (( n )) || { rmdir "$dir" 2>/dev/null; die "Nothing installed for '$font'."; }
  finish "$dir" "$font ($n files, ${matched%%/*})"
}

# ========== 3. Nerd Fonts ==========
install_nerd() {
  local list font zip sel="" dir
  list=$(gum spin --spinner dot --title "Fetching Nerd Font list..." -- \
    curl -fsSL https://api.github.com/repos/ryanoasis/nerd-fonts/releases/latest \
    | grep -oE '"browser_download_url": *"[^"]+\.zip"' | sed -E 's#.*/([^/]+)\.zip"#\1#' | sort -u)
  [[ -n "$list" ]] || die "Failed to fetch Nerd Font list (GitHub rate limit?)."
  font=$(gum filter --placeholder "🎨 Search Nerd Fonts..." <<<"$list") || true
  [[ -n "$font" ]] || bye "No font selected."

  zip="$tmp/$font.zip"
  gum spin --spinner dot --title "📦 Downloading $font.zip..." -- \
    curl -fsSL -o "$zip" "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$font.zip" || die "Download failed."
  sel=$(unzip -Z1 "$zip" | grep -Ei '\.(ttf|otf)$' | gum choose --no-limit --selected="*" --header "📝 Select files (Space toggle, Enter confirm):") || true
  [[ -n "$sel" ]] || bye "No files selected."

  dir="$HOME/.local/share/fonts/NerdFonts/$font"; mkdir -p "$dir"
  while read -r f; do unzip -joq "$zip" "$f" -d "$dir"; done <<<"$sel"
  finish "$dir" "$font ($(wc -l <<<"$sel") files)"
}

# ========== 4. Pick a source ==========
src="${1:-}"
[[ -n "$src" ]] || src=$(gum choose --header "Install fonts from:" "Google Fonts" "Nerd Fonts") || true
case "$src" in
  google|"Google Fonts") install_google ;;
  nerd|"Nerd Fonts") install_nerd ;;
  "") bye "Nothing chosen." ;;
  *) die "usage: font-installer.sh [google|nerd]" ;;
esac

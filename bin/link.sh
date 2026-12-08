#!/usr/bin/env bash
# link.sh - symlink the repo's config dirs into $HOME (whole-directory links).
# Usage: bin/link.sh [--check | --dry-run | --undo] [--home DIR]
#   (default)   link every entry; a real target is moved to <target>.pre-dotfiles.<date>
#               and its extra files are carried into the repo dir
#   --check     print OK/MISSING/WRONG per entry, exit 1 if any is not OK
#   --dry-run   print what would happen, change nothing
#   --undo      unlink our symlinks and move the newest backup back
#   --home DIR  use DIR instead of $HOME (tests)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOME_DIR="$HOME"
MODE=apply

# repo path (under config/) | target (under home)
ENTRIES=(
  "config/hypr|.config/hypr"
  "config/quickshell|.config/quickshell"
  "config/ghostty|.config/ghostty"
  "config/gtk-3.0|.config/gtk-3.0"
  "config/gtk-4.0|.config/gtk-4.0"
  "config/fontconfig|.config/fontconfig"
  "config/icons/default|.icons/default"
  "config/systemd/user/app-com.mitchellh.ghostty.service.d|.config/systemd/user/app-com.mitchellh.ghostty.service.d"
  "config/x11/Xresources|.Xresources"
)

while (($#)); do
  case "$1" in
    --check) MODE=check ;;
    --dry-run) MODE=dry ;;
    --undo) MODE=undo ;;
    --home)
      [[ -n "${2:-}" ]] || { echo "--home needs a DIR" >&2; exit 2; }
      HOME_DIR="$2"; shift ;;
    -h|--help) sed -n '2,9p' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

STAMP="$(date +%F)"
changed=0
bad=0

say() { echo "$*"; }

# is_ours TARGET SRC: target is a symlink pointing at SRC
is_ours() {
  [[ -L "$1" ]] && [[ "$(readlink "$1")" == "$2" ]]
}

# newest_backup TARGET: newest TARGET.pre-dotfiles.* (empty if none)
newest_backup() {
  local t="$1" found
  found="$(compgen -G "$t.pre-dotfiles.*" || true)"
  [[ -n "$found" ]] || return 0
  printf '%s\n' "$found" | sort -V | tail -n 1
}

# carry FROM DESTDIR: copy files missing in the repo dir, print each
carry() {
  local from="$1" dest="$2" rel
  while IFS= read -r -d '' rel; do
    rel="${rel#./}"
    case "$rel" in *.bak*|*.backup*|*__pycache__*|*.goutputstream-*) continue ;; esac
    [[ -e "$dest/$rel" || -L "$dest/$rel" ]] && continue
    if [[ "$MODE" == dry ]]; then
      say "  would carry: $rel"
    else
      mkdir -p "$(dirname "$dest/$rel")"
      cp -a "$from/$rel" "$dest/$rel"
      say "  carried: $rel   (gitignore it if it is local-only)"
    fi
  done < <(cd "$from" && find . \( -type f -o -type l \) -print0 | sort -z)
}

do_link() {
  local src="$1" target="$2" bak n was_dir=0
  if is_ours "$target" "$src"; then
    say "ok       $target"; return 0
  fi
  changed=1
  if [[ -e "$target" || -L "$target" ]]; then
    [[ -d "$target" && ! -L "$target" ]] && was_dir=1
    bak="$target.pre-dotfiles.$STAMP"
    n=1
    while [[ -e "$bak" || -L "$bak" ]]; do n=$((n + 1)); bak="$target.pre-dotfiles.$STAMP-$n"; done
    say "backup   $target -> $bak"
    if [[ "$MODE" != dry ]]; then mv "$target" "$bak"; fi
    if ((was_dir)); then
      if [[ "$MODE" == dry ]]; then
        carry "$target" "$src"
      else
        mkdir -p "$src"
        carry "$bak" "$src"
      fi
    fi
  fi
  say "link     $target -> $src"
  if [[ "$MODE" != dry ]]; then
    mkdir -p "$(dirname "$target")"
    [[ "${src##*/}" == Xresources ]] || mkdir -p "$src"
    ln -s "$src" "$target"
  fi
}

do_check() {
  local src="$1" target="$2"
  if is_ours "$target" "$src"; then say "OK       $target"
  elif [[ -e "$target" || -L "$target" ]]; then say "WRONG    $target"; bad=1
  else say "MISSING  $target"; bad=1
  fi
}

do_undo() {
  local src="$1" target="$2" bak
  if ! is_ours "$target" "$src"; then
    if [[ -e "$target" || -L "$target" ]]; then
      say "refuse   $target is not our symlink"; bad=1
    else
      say "skip     $target (absent)"
    fi
    return 0
  fi
  changed=1
  bak="$(newest_backup "$target")"
  say "unlink   $target"
  if [[ -n "$bak" ]]; then say "restore  $bak -> $target"; fi
  if [[ "$MODE" != dry ]]; then
    unlink "$target"
    if [[ -n "$bak" ]]; then mv "$bak" "$target"; fi
  fi
}

for entry in "${ENTRIES[@]}"; do
  src="$ROOT/${entry%%|*}"
  target="$HOME_DIR/${entry#*|}"
  case "$MODE" in
    check) do_check "$src" "$target" ;;
    undo) do_undo "$src" "$target" ;;
    *) do_link "$src" "$target" ;;
  esac
done

if [[ "$MODE" == check ]]; then exit "$bad"; fi
if ((changed == 0)) && ((bad == 0)); then say "nothing to do"; fi
exit "$bad"

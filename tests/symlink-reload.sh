#!/usr/bin/env bash
# Does an inotify watch made like Hyprland's ConfigWatcher
# (IN_MODIFY | IN_DONT_FOLLOW on the config path) still fire when the config
# is a symlink into the repo?
#   A = directory symlink  (~/.config/hypr -> repo/config/hypr), watch hypr/hyprland.conf
#   B = per-file symlink   (~/.config/hypr/hyprland.conf -> repo file)
# Exit 0 if case A passes (the case we need). Case B is informational.
set -euo pipefail

tmp=$(mktemp -d)
trap 'trash "$tmp" 2>/dev/null || true' EXIT

mkdir -p "$tmp/repo/hypr" "$tmp/cfgA" "$tmp/cfgB"
printf 'general { gaps_in = 1 }\n' >"$tmp/repo/hypr/hyprland.conf"
ln -s "$tmp/repo/hypr" "$tmp/cfgA/hypr"
mkdir -p "$tmp/cfgB/hypr"
ln -s "$tmp/repo/hypr/hyprland.conf" "$tmp/cfgB/hypr/hyprland.conf"

probe() { # $1 = watched path, $2 = file to modify in place
  python3 -I - "$1" "$2" <<'PY'
import ctypes, os, select, sys
IN_MODIFY, IN_DONT_FOLLOW = 0x2, 0x02000000
libc = ctypes.CDLL(None, use_errno=True)
fd = libc.inotify_init1(os.O_NONBLOCK)
wd = libc.inotify_add_watch(fd, sys.argv[1].encode(), IN_MODIFY | IN_DONT_FOLLOW)
if wd < 0:
    print("add_watch failed errno", ctypes.get_errno()); sys.exit(2)
with open(sys.argv[2], "a") as f:   # in-place write, same inode
    f.write("# touched\n")
r, _, _ = select.select([fd], [], [], 1.0)
sys.exit(0 if r and os.read(fd, 4096) else 1)
PY
}

rc=0
if probe "$tmp/cfgA/hypr/hyprland.conf" "$tmp/repo/hypr/hyprland.conf"; then
  echo "PASS A dir symlink: in-place edit seen"
else
  echo "FAIL A dir symlink: no event"; rc=1
fi
if probe "$tmp/cfgB/hypr/hyprland.conf" "$tmp/repo/hypr/hyprland.conf"; then
  echo "PASS B file symlink: in-place edit seen"
else
  echo "FAIL B file symlink: no event (informational; use dir links)"
fi
exit "$rc"

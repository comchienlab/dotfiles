#!/usr/bin/env python3
# Super+Tab: focus next/prev window in the current workspace, then maximize it.
import json, subprocess, sys
h = lambda *a: subprocess.run(["hyprctl", *a], capture_output=True, text=True).stdout
ws = json.loads(h("activeworkspace", "-j"))["id"]
wins = sorted((c for c in json.loads(h("clients", "-j")) if c["workspace"]["id"] == ws and c["mapped"]),
              key=lambda c: c["address"])
if not wins: sys.exit()
act = json.loads(h("activewindow", "-j") or "{}").get("address")
addrs = [c["address"] for c in wins]
i = addrs.index(act) if act in addrs else -1
nxt = addrs[(i + (-1 if sys.argv[1:] == ["prev"] else 1)) % len(addrs)]
h("dispatch", "focuswindow", f"address:{nxt}")
h("dispatch", "alterzorder", "top")
if json.loads(h("activewindow", "-j"))["fullscreen"] == 0:
    h("dispatch", "fullscreenstate", "1", "1")

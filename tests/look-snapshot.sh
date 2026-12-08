#!/usr/bin/env bash
# look-snapshot.sh - print a normalized, sorted list of RESOLVED look values.
# Read-only. Run before and after a config restructure; an empty diff means nothing visible changed.
#   bash tests/look-snapshot.sh > before.txt ; ... ; bash tests/look-snapshot.sh | diff before.txt -
# Options: --home DIR  read config files from DIR (default $HOME). Live-state probes
#          (hyprctl, gsettings, fc-match, xrdb) always query the running session.
set -euo pipefail

HOME_DIR=$HOME
while [ $# -gt 0 ]; do
  case $1 in
    --home) [ $# -ge 2 ] || { echo "look-snapshot: --home needs a directory" >&2; exit 2; }
            HOME_DIR=$2; shift 2 ;;
    -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
    *) echo "look-snapshot: unknown option $1" >&2; exit 2 ;;
  esac
done
CFG=$HOME_DIR/.config

PY=$(cat <<'PYEOF'
import glob, json, os, re, sys

HOME, CFG = sys.argv[1], sys.argv[2]
cmd = sys.argv[3]

def read(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return None

def hexnorm(m):
    return m.group(0).lower()

# ---------------------------------------------------------------- hyprlang
HYPR_SECTIONS = {"general", "decoration", "animations", "misc", "input", "cursor"}
HEX_FN = re.compile(r"\b(rgba?)\(([0-9a-fA-F]{6}|[0-9a-fA-F]{8})\)")

def norm_color_fn(m):
    h = m.group(2).lower()
    if len(h) == 6:
        h += "ff"
    return "rgba(" + h + ")"

def hypr_norm(v):
    v = re.sub(r"\s+", " ", v).strip()
    v = HEX_FN.sub(norm_color_fn, v)
    v = re.sub(r"\b0x([0-9a-fA-F]{8})\b", lambda m: "0x" + m.group(1).lower(), v)
    return v

def strip_comment(line):
    line = line.strip()
    if line.startswith("#"):
        return ""
    return re.sub(r"\s#(\s.*)?$", "", line).strip()

def expand(p, base):
    p = p.strip()
    if p.startswith("~"):
        p = HOME + p[1:]
    p = p.replace("$HOME", HOME)
    return p if os.path.isabs(p) else os.path.join(base, p)

def flatten(path, seen, defs, out, stack):
    real = os.path.realpath(path)
    if real in seen:
        return
    seen.add(real)
    text = read(path)
    if text is None:
        return
    base = os.path.dirname(path)
    for raw in text.splitlines():
        line = strip_comment(raw)
        if not line:
            continue
        if line == "}":
            if stack:
                stack.pop()
            continue
        m = re.match(r"^([A-Za-z0-9_:.\-\[\]]+)\s*\{$", line)
        if m:
            stack.append(m.group(1))
            continue
        m = re.match(r"^source\s*=\s*(.+)$", line)
        if m:
            p = expand(m.group(1), base)
            for f in sorted(glob.glob(p)) or [p]:
                flatten(f, seen, defs, out, [])
            continue
        m = re.match(r"^(\$[A-Za-z0-9_]+)\s*=\s*(.*)$", line)
        if m:
            defs[m.group(1)] = m.group(2).strip()
            continue
        m = re.match(r"^([^=]+?)\s*=\s*(.*)$", line)
        if m:
            out.append((".".join(stack), m.group(1).strip(), m.group(2)))
        else:
            out.append((".".join(stack), line, None))

def subst(s, defs):
    names = sorted(defs, key=len, reverse=True)
    for _ in range(6):
        new = s
        for n in names:
            new = new.replace(n, defs[n])
        if new == s:
            break
        s = new
    return s

def hypr_resolve(path):
    defs, out = {}, []
    flatten(path, set(), defs, out, [])
    for k in list(defs):
        defs[k] = subst(defs[k], {n: v for n, v in defs.items() if n != k})
    res = []
    for sec, key, val in out:
        key = hypr_norm(subst(key, defs))
        val = None if val is None else hypr_norm(subst(val, defs))
        res.append((sec, key, val))
    return res

HYPR_FILES = ["hyprland.conf", "hyprlock.conf", "hypridle.conf", "hyprpaper.conf"]

def cmd_hypr():
    for name in HYPR_FILES:
        p = os.path.join(CFG, "hypr", name)
        if read(p) is None:
            print(name + ": <missing>")
            continue
        for sec, key, val in hypr_resolve(p):
            body = key if val is None else key + " = " + val
            print(name + ": " + (("[" + sec + "] ") if sec else "") + body)

def cmd_hypr_options():
    p = os.path.join(CFG, "hypr", "hyprland.conf")
    names = set()
    for sec, key, val in hypr_resolve(p):
        if val is None or not sec:
            continue
        parts = sec.split(".")
        if parts[0] not in HYPR_SECTIONS:
            continue
        if parts[0] == "animations" and key in ("bezier", "animation"):
            continue
        if " " in key:
            continue
        names.add(":".join(parts + [key]))
    for n in sorted(names):
        print(n)

# ---------------------------------------------------------------- gtk css
def css_inline(path, seen):
    real = os.path.realpath(path)
    text = read(path)
    if text is None or real in seen:
        return ""
    seen = seen | {real}
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    base = os.path.dirname(path)
    def imp(m):
        target = m.group(1) or m.group(2)
        if target.startswith("resource:") or target.startswith("file:"):
            return m.group(0)
        sub = target if os.path.isabs(target) else os.path.join(base, target)
        return css_inline(sub, seen)
    return re.sub(r"@import\s+(?:url\(\s*[\"']?([^\"')]+)[\"']?\s*\)|[\"']([^\"']+)[\"'])\s*;", imp, text)

def css_norm_val(v):
    v = re.sub(r"\s+", " ", v).strip()
    v = re.sub(r"#[0-9a-fA-F]{3,8}\b", hexnorm, v)
    v = re.sub(r"\s*,\s*", ",", v)
    v = re.sub(r"\(\s+", "(", v)
    v = re.sub(r"\s+\)", ")", v)
    return v

def css_emit(ver, stack, buf):
    decl = css_norm_val(buf)
    if decl:
        m = re.match(r"^([^:]+?)\s*:\s*(.*)$", decl)
        d2 = (m.group(1) + ": " + m.group(2)) if m else decl
        print(ver + "/gtk.css: " + " > ".join(stack) + " { " + d2 + " }")

def cmd_gtk():
    for ver in ("gtk-3.0", "gtk-4.0"):
        d = os.path.join(CFG, ver)
        text = css_inline(os.path.join(d, "gtk.css"), frozenset())
        defs = {}
        def grab(m):
            defs[m.group(1)] = m.group(2).strip()
            return ""
        text = re.sub(r"@define-color\s+([A-Za-z0-9_\-]+)\s+([^;]+);", grab, text)
        names = sorted(defs, key=len, reverse=True)
        for _ in range(6):
            new = text
            for n in names:
                new = re.sub(r"@" + re.escape(n) + r"(?![A-Za-z0-9_\-])", lambda m, n=n: defs[n], new)
            if new == text:
                break
            text = new
        stack, buf = [], ""
        for ch in text:
            if ch == "{":
                stack.append(css_norm_val(buf)); buf = ""
            elif ch == ";":
                css_emit(ver, stack, buf); buf = ""
            elif ch == "}":
                css_emit(ver, stack, buf); buf = ""
                if stack:
                    stack.pop()
            else:
                buf += ch
        ini = read(os.path.join(d, "settings.ini"))
        if ini is None:
            print(ver + "/settings.ini: <missing>")
        else:
            for raw in ini.splitlines():
                s = raw.strip()
                if not s or s[0] in "#;":
                    continue
                m = re.match(r"^([^=]+?)\s*=\s*(.*)$", s)
                print(ver + "/settings.ini: " + ((m.group(1) + "=" + m.group(2)) if m else s))

# ---------------------------------------------------------------- fonts
def cmd_fcfamilies():
    fams = set()
    for p in sorted(glob.glob(os.path.join(CFG, "fontconfig", "conf.d", "*.conf")) + [os.path.join(CFG, "fontconfig", "fonts.conf")]):
        t = read(p)
        if t:
            fams.update(x.strip() for x in re.findall(r"<family>([^<]+)</family>", t))
    for f in sorted(fams):
        print(f)

# ---------------------------------------------------------------- quickshell
def hex8(h):
    """'#rrggbb' -> '#rrggbbff'; '#aarrggbb' (Qt/CSS ARGB) -> '#rrggbbaa'."""
    h = h.lower().lstrip("#")
    if len(h) == 6:
        return "#" + h + "ff"
    if len(h) == 8:
        return "#" + h[2:] + h[:2]
    return "#" + h

def num(expr):
    expr = expr.strip()
    if "/" in expr:
        a, b = expr.split("/", 1)
        return float(a) / float(b)
    return float(expr)

def to_byte(v):
    return max(0, min(255, int(round(v * 255 + 1e-9))))

def glyph(s):
    s = re.sub(r"\\u([0-9a-fA-F]{4})", lambda m: chr(int(m.group(1), 16)), s)
    return "U+" + "+".join("%04X" % ord(c) for c in s)

def is_pua(c):
    return 0xE000 <= ord(c) <= 0xF8FF or ord(c) >= 0xF0000

def fmt_json(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, float) and v == int(v):
        return str(int(v))
    if isinstance(v, str):
        if re.fullmatch(r"#(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{8})", v):
            return hex8(v)
        if v and all(is_pua(c) for c in v):
            return glyph(v)
        if re.fullmatch(r"(?:\\u[0-9a-fA-F]{4})+", v):
            return glyph(v)
        return v
    return json.dumps(v, sort_keys=True, separators=(",", ":"))

def fmt_qml(raw):
    raw = re.sub(r"\s//.*$", "", raw).strip()
    m = re.match(r"^Qt\.rgba\((.*)\)$", raw)
    if m:
        r, g, b, a = [to_byte(num(x)) for x in m.group(1).split(",")]
        return "#%02x%02x%02x%02x" % (r, g, b, a)
    m = re.match(r'^"((?:[^"\\]|\\.)*)"$', raw)
    if m:
        return fmt_json(m.group(1))
    return raw

def cmd_qs():
    d = os.path.join(CFG, "quickshell")
    pj, tm = os.path.join(d, "palette.json"), os.path.join(d, "theme-map.json")
    if os.path.exists(pj) and os.path.exists(tm):
        pal = json.loads(read(pj))
        for old, path in sorted(json.loads(read(tm)).items()):
            cur = pal
            for part in path.split("."):
                cur = cur.get(part, "<missing>") if isinstance(cur, dict) else "<missing>"
            print("qs: " + old + "=" + fmt_json(cur))
        return
    text = read(os.path.join(d, "shell.qml"))
    if text is None:
        print("qs: <missing shell.qml>")
        return
    lines = text.splitlines()[:90]
    i = 0
    while i < len(lines):
        ln = lines[i]
        if re.match(r"^    readonly property var ph: \(\{", ln):
            block = ""
            while i < len(lines):
                block += lines[i] + "\n"
                if "})" in lines[i]:
                    break
                i += 1
            for k, v in re.findall(r'(\w+)\s*:\s*"((?:[^"\\]|\\.)*)"', block):
                print("qs: ph." + k + "=" + glyph(v))
        else:
            m = re.match(r"^    readonly property (\S+) (\w+):\s*(.+?)\s*$", ln)
            if m:
                print("qs: " + m.group(2) + "=" + fmt_qml(m.group(3)))
        i += 1

{"hypr": cmd_hypr, "hypr-options": cmd_hypr_options, "gtk": cmd_gtk,
 "fcfamilies": cmd_fcfamilies, "qs": cmd_qs}[cmd]()
PYEOF
)
py() { python3 -I -c "$PY" "$HOME_DIR" "$CFG" "$@"; }

# attach to the running Hyprland session if the env does not already say which
if [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
  sig=$(find "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr" -mindepth 1 -maxdepth 1 -type d -printf '%T@ %f\n' 2>/dev/null | sort -rn | head -1 | cut -d' ' -f2 || true)
  [ -z "$sig" ] || export HYPRLAND_INSTANCE_SIGNATURE=$sig
fi

snapshot() {
  # 1. hyprctl getoption for every option set in hyprland.conf
  if command -v hyprctl >/dev/null 2>&1; then
    while IFS= read -r opt; do
      [ -n "$opt" ] || continue
      val=$(hyprctl getoption "$opt" 2>&1 | grep -v '^$' | tr '\n' ' ' | sed 's/[[:space:]]*$//' || true)
      echo "hyprctl: $opt = ${val:-<none>}"
    done < <(py hypr-options)
  else
    echo "hyprctl: <not installed>"
  fi

  # 2. hypr files, resolved
  py hypr

  # 3. ghostty resolved non-default config
  if command -v ghostty >/dev/null 2>&1; then
    XDG_CONFIG_HOME=$CFG ghostty +show-config 2>&1 | sed -E '/^[[:space:]]*(#|$)/d; /^config-file[[:space:]]*=/d; s/[[:space:]]+/ /g; s/^/ghostty: /' || true
  else
    echo "ghostty: <not installed>"
  fi

  # 4. gtk css + settings.ini
  py gtk

  # 5. gsettings
  if command -v gsettings >/dev/null 2>&1; then
    for k in font-name document-font-name monospace-font-name cursor-theme cursor-size gtk-theme icon-theme color-scheme; do
      echo "gsettings: $k = $(gsettings get org.gnome.desktop.interface "$k" 2>&1 || true)"
    done
  fi

  # 6. fontconfig matches
  if command -v fc-match >/dev/null 2>&1; then
    fams=$(py fcfamilies)
    while IFS= read -r fam; do
      echo "fc-match: $fam -> $(fc-match -f '%{family}|%{style}|%{file}' "$fam" 2>&1 || true)"
    done < <(printf '%s\n' sans-serif serif monospace system-ui "$fams" | sed '/^$/d' | sort -u)
  fi

  # 7. cursor: Xresources + icon theme
  if command -v xrdb >/dev/null 2>&1; then
    xrdb -query 2>/dev/null | grep -i cursor | sed -E 's/[[:space:]]+/ /g; s/^/xrdb: /' || true
  fi
  if [ -r "$HOME_DIR/.icons/default/index.theme" ]; then
    sed -n 's/^[[:space:]]*\(Inherits\)[[:space:]]*=[[:space:]]*/icons: \1=/p' "$HOME_DIR/.icons/default/index.theme"
  else
    echo "icons: <missing index.theme>"
  fi

  # 8. quickshell tokens (old shell.qml roots, or palette.json via theme-map.json)
  py qs
}

snapshot | LC_ALL=C sort

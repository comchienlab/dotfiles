#!/usr/bin/env bash
# privacy-scan.sh [--staged | DIR]
# Fails (exit 1) when files hold secrets, personal emails, backup files or big binaries.
# Prints file:line + rule only, never the matched text.
# A line containing "privacy-scan: allow" is skipped.
set -euo pipefail

MAX_BIN=$((500 * 1024))
mode=${1:---staged}
case "$mode" in
  -h | --help)
    echo "usage: privacy-scan.sh [--staged | DIR]"
    exit 0
    ;;
esac

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
found=0

report() { # file line rule
  printf '%s:%s: %s\n' "$1" "$2" "$3"
  found=1
}

# name|PCRE
rules=(
  'private-key|-----BEGIN ([A-Z]+ )*PRIVATE KEY( BLOCK)?-----'
  'github-token|\b(ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{30,}'
  'github-pat|github_pat_[A-Za-z0-9_]{20,}'
  'anthropic-key|sk-ant-[A-Za-z0-9_-]{20,}'
  'openai-style-key|(?<![A-Za-z0-9])sk-[A-Za-z0-9_-]{20,}'
  'aws-access-key|\b(AKIA|ASIA)[0-9A-Z]{16}\b'
  'google-api-key|AIza[0-9A-Za-z_-]{35}'
  'slack-token|xox[abp]-[0-9A-Za-z-]{10,}'
  'gitlab-token|glpat-[0-9A-Za-z_-]{20,}'
  'jwt|\beyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}'
  'firecrawl-key|(?<![A-Za-z0-9])fc-[A-Za-z0-9]{32}'
  'generic-secret|(?i)(api[_-]?key|secret|token|password)\s*[:=]\s*["'"'"']?[A-Za-z0-9_\-]{16,}'
)
email_re='[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}'
bin_re='\.(ttf|otf|woff2?|deb|png|jpe?g|gif|webp|ico)$'
bak_re='\.(bak|backup)([._-].*)?$'

scan_content() { # report-name file-to-read
  local name=$1 src=$2 rule re out ln
  for rule in "${rules[@]}"; do
    re=${rule#*|}
    out=$(grep -nIP -- "$re" "$src" 2>/dev/null | grep -v 'privacy-scan: allow' | cut -d: -f1 || true)
    for ln in $out; do report "$name" "$ln" "${rule%%|*}"; done
  done
  # emails: skip noreply, example.com, git@ ssh remotes
  out=$(grep -noIP -- "$email_re" "$src" 2>/dev/null |
    grep -viE '^[0-9]+:(git@|[^:]*noreply|[^:]*@example\.com$)' | cut -d: -f1 | sort -un || true)
  for ln in $out; do
    if grep -q 'privacy-scan: allow' <<<"$(sed -n "${ln}p" "$src")"; then continue; fi
    report "$name" "$ln" "email"
  done
}

check_file() { # report-name size read-from
  local name=$1 size=$2 src=$3
  if [[ $name =~ $bak_re ]]; then report "$name" 0 "backup-file"; fi
  if [[ $name =~ $bin_re ]] && ((size > MAX_BIN)); then report "$name" 0 "large-binary-${size}B"; fi
  scan_content "$name" "$src"
}

if [[ $mode == --staged ]]; then
  cd "$(git rev-parse --show-toplevel)"
  while IFS= read -r -d '' f; do
    blob="$tmp/blob"
    git show ":$f" >"$blob" 2>/dev/null || continue
    check_file "$f" "$(stat -c %s "$blob")" "$blob"
  done < <(git diff --cached --name-only --diff-filter=ACMR -z)
else
  [[ -d $mode ]] || { echo "not a directory: $mode" >&2; exit 2; }
  cd "$mode"
  while IFS= read -r -d '' f; do
    f=${f#./}
    [[ -f $f && ! -L $f ]] || continue
    check_file "$f" "$(stat -c %s "$f")" "$f"
  done < <(find . -path ./.git -prune -o -type f -print0)
fi

if ((found)); then
  echo "privacy-scan: FAILED (matched text is never printed)" >&2
  exit 1
fi
echo "privacy-scan: clean"

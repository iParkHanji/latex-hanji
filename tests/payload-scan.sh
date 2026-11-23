#!/usr/bin/env bash
# Fail if tracked files, file names or any commit in history match the private
# denylist. The list is never committed; without it the scan is skipped loudly.
set -uo pipefail
repo="${HANJI_SCAN_REPO:-$(cd "$(dirname "$0")/.." && pwd)}"   # override: tests only
denylist="${HANJI_DENYLIST:-$HOME/.local/share/latex-hanji/denylist}"
if [[ ! -f "$denylist" ]]; then
  echo "WARNING: payload scan SKIPPED — no denylist" >&2
  exit 0
fi
cd "$repo" || exit 1
found=0
tmp="$(mktemp)"
if git grep -n -i -F -f "$denylist" >"$tmp" 2>/dev/null; then
  echo "payload-scan: tracked file contents match the denylist:"; cat "$tmp"; found=1
fi
if git ls-files | grep -i -F -f "$denylist"; then
  echo "payload-scan: tracked file names match the denylist"; found=1
fi
# History goes to a file first: grepping a pipe under pipefail can lose the
# match to SIGPIPE and report a leak as clean.
if git rev-parse -q --verify HEAD >/dev/null; then
  git log -p --all >"$tmp.log"
  if grep -i -F -f "$denylist" "$tmp.log" >"$tmp.hits"; then
    echo "payload-scan: Git history matches the denylist:"; head -20 "$tmp.hits"; found=1
  fi
fi
rm -f "$tmp" "$tmp.log" "$tmp.hits"
(( found )) && exit 1
echo "payload-scan: clean ($(git ls-files | wc -l | tr -d ' ') tracked files, $(git rev-list --all --count 2>/dev/null || echo 0) commits)"

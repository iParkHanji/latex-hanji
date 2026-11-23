#!/usr/bin/env bash
# Fail if any tracked or new file repeats text from the design mockups (the
# samples must be original). The phrase list is private and never committed;
# without it the scan is skipped loudly.
set -uo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
list="${HANJI_MOCKUP_PHRASES:-$HOME/.local/share/latex-hanji/mockup-phrases}"
if [[ ! -f "$list" ]]; then
  echo "WARNING: mockup scan SKIPPED — no phrase list" >&2
  exit 0
fi
cd "$repo" || exit 1
if git grep -n -i -F --untracked -f "$list" -- . ':!docs/images'; then
  echo "mockup-scan: the files above repeat mockup text"
  exit 1
fi
echo "mockup-scan: clean"

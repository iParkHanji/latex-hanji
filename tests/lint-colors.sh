#!/usr/bin/env bash
# Fail if a template file names a literal colour instead of a hanji* role.
# Comment lines (TeX %, Lua --, Elisp ;) are ignored. hanji-colors.sty is the
# one place literal values are allowed.
set -uo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
shopt -s nullglob
files=()
for f in "$repo"/tex/*.cls "$repo"/tex/*.sty "$repo"/pandoc/* "$repo"/emacs/*; do
  [[ "$(basename "$f")" == hanji-colors.sty ]] && continue
  files+=("$f")
done
(( ${#files[@]} )) || { echo "lint-colors: no files yet"; exit 0; }
hits=$(grep -nHE '\b(white|black|gray|grey)\b|HTML\}\{[0-9A-Fa-f]{6}|#[0-9A-Fa-f]{6}' "${files[@]}" \
  | grep -vE '^[^:]+:[0-9]+:[[:space:]]*(%|--|;)' || true)
if [[ -n "$hits" ]]; then
  echo "lint-colors: literal colours found (use hanji* roles):"
  echo "$hits"
  exit 1
fi
echo "lint-colors: ${#files[@]} files clean"

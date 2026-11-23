#!/usr/bin/env bash
# install.sh — link latex-hanji into your personal TeX tree and PATH.
# Links (not copies), so pulling the repo updates the installed classes.
#   tex/*            → $TEXMFHOME/tex/latex/hanji/
#   bin/hanji-export → ~/.local/bin/hanji-export
set -euo pipefail
repo="$(cd "$(dirname "$0")" && pwd)"
texmf="$(kpsewhich -var-value TEXMFHOME)"
[[ -n "$texmf" ]] || { echo "install: kpsewhich found no TEXMFHOME; is TeX Live installed?" >&2; exit 1; }
dest="$texmf/tex/latex/hanji"
mkdir -p "$dest" "$HOME/.local/bin"
for f in "$repo"/tex/*.sty "$repo"/tex/*.cls; do
  ln -sfn "$f" "$dest/$(basename "$f")"
done
ln -sfn "$repo/bin/hanji-export" "$HOME/.local/bin/hanji-export"
texhash "$texmf" >/dev/null 2>&1 || true
echo "install: linked $(ls "$dest" | wc -l | tr -d ' ') files into $dest"
echo "install: linked hanji-export into $HOME/.local/bin"
echo "check:   kpsewhich hanji-article.cls beamerthemehanji.sty"

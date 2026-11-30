#!/usr/bin/env bash
# Run every latex-hanji check. Prints PASS/FAIL per check and exits non-zero
# on any failure.
set -uo pipefail
source "$(dirname "$0")/lib.sh"
mkdir -p "$BUILD"
pass=0; fail=0; failed=()

check() {  # check NAME COMMAND...
  local name="$1"; shift
  local log="$BUILD/check-${name//[^A-Za-z0-9_-]/_}.txt"
  if "$@" >"$log" 2>&1; then
    printf '  PASS  %s\n' "$name"; pass=$((pass + 1))
  else
    printf '  FAIL  %s  (log: %s)\n' "$name" "${log#$REPO/}"; tail -8 "$log" | sed 's/^/        /'
    fail=$((fail + 1)); failed+=("$name")
  fi
}

echo "latex-hanji checks"
check contrast      python3 -I "$REPO/tests/test_contrast.py"
check lint-colors   bash "$REPO/tests/lint-colors.sh"
# Drawn-on backgrounds that the pair list assumes (spec §5: hanjiCard holds ink only).
check "highlighted code on hanjiPaper" grep -q 'renewenvironment{Shaded}{\\begin{tcolorbox}\[hanji/code, colback=hanjiPaper\]}' "$REPO/tex/hanji-pandoc.sty"
check "beamer example text passes on blocks" grep -q 'setbeamercolor{example text}{fg=hanjiGreenOnSurface}' "$REPO/tex/beamercolorthemehanji.sty"
check "surface boxes recolour links" grep -q 'hanji@surfacelinks' "$REPO/tex/hanji-blocks.sty"
check payload-scan  bash "$REPO/tests/payload-scan.sh"
check mockup-scan   bash "$REPO/tests/mockup-scan.sh"
scan_catches_deep_history() {  # 40k leaked lines, since deleted, must still fail the scan
  local d="$BUILD/scan" word; word="$(head -n1 "${HANJI_DENYLIST:-$HOME/.local/share/latex-hanji/denylist}" 2>/dev/null)" || return 1
  [[ -n "$word" ]] || return 1
  rm -rf "$d"; mkdir -p "$d"; git -C "$d" init -q
  for i in $(seq 1 40000); do echo "line $i $word"; done > "$d/leak.txt"
  git -C "$d" add leak.txt && git -C "$d" -c user.name=t -c user.email=t@example.invalid -c commit.gpgsign=false commit -qm leak
  git -C "$d" rm -q leak.txt && git -C "$d" -c user.name=t -c user.email=t@example.invalid -c commit.gpgsign=false commit -qm clean
  ! HANJI_SCAN_REPO="$d" bash "$REPO/tests/payload-scan.sh" >/dev/null 2>&1
}
[[ -f "${HANJI_DENYLIST:-$HOME/.local/share/latex-hanji/denylist}" ]] && check "payload-scan catches deep history" scan_catches_deep_history

# Further checks are appended by later tasks below this line.
# @checks
# ── Task 3: article class core ──
FIX="$REPO/tests/fixtures"
article_fonts() {  # PDF must embed the three families
  local f; f="$(pdffonts "$1")"
  grep -q Pretendard <<<"$f" && grep -q Iosevka <<<"$f" && grep -qi NotoSerif <<<"$f"
}
too_many_metrics_fails() {
  ! compile_tex "$FIX/article-too-many-metrics.tex" light "$BUILD" \
    && grep -q 'at most 4 metrics' "$BUILD/article-too-many-metrics-light.log"
}
for mode in light dark print; do
  check "article-layout [$mode]"  compile_tex "$FIX/article-layout.tex" "$mode" "$BUILD"
  check "article-minimal [$mode]" compile_tex "$FIX/article-minimal.tex" "$mode" "$BUILD"
  check "article-fonts [$mode]"   article_fonts "$(pdf_path "$FIX/article-layout.tex" "$mode" "$BUILD")"
  check "article-bbox [$mode]"    python3 -I "$REPO/tests/check_bbox.py" \
    "$(pdf_path "$FIX/article-layout.tex" "$mode" "$BUILD")" --expect SN-6
done
check "article-too-many-metrics fails" too_many_metrics_fails
check "no title (.tex)" compile_tex "$FIX/article-no-title.tex" light "$BUILD"
check "sidenotes inside blocks" compile_tex "$FIX/article-sidenote-in-box.tex" light "$BUILD"
check "sidenotes inside blocks kept" python3 -I "$REPO/tests/check_bbox.py" "$(pdf_path "$FIX/article-sidenote-in-box.tex" light "$BUILD")" \
  --expect NOTE-IN-FINDING NOTE-IN-PROMPT NOTE-IN-TURN NOTE-IN-CAVEAT NOTE-IN-BEFORE NOTE-OUTSIDE
check "margin collisions fixture" compile_tex "$FIX/article-margin-collisions.tex" light "$BUILD"
check "margin notes never overprint" python3 -I "$REPO/tests/check_bbox.py" "$(pdf_path "$FIX/article-margin-collisions.tex" light "$BUILD")" --no-overlap
check "layout fixture has no overprint" python3 -I "$REPO/tests/check_bbox.py" "$(pdf_path "$FIX/article-layout.tex" light "$BUILD")" --no-overlap
verbatim_turns() {  # PDF keeps every character and line of the commands
  local t; t="$(pdftotext -layout "$1" -)" || return 1
  grep -qF 'echo ${HOME}' <<<"$t" && grep -qF "awk '{print \$1}'" <<<"$t" \
    && grep -qF -e '-exec rm {} \;' <<<"$t" && grep -qF '$ ls -1' <<<"$t" \
    && grep -qE '^ *first-line *$' <<<"$t" && grep -qE '^ *second-line *$' <<<"$t"
}
check "turns verbatim (.tex)" compile_tex "$FIX/turns-verbatim.tex" light "$BUILD"
check "turns keep commands (.tex)" verbatim_turns "$(pdf_path "$FIX/turns-verbatim.tex" light "$BUILD")"
check "turns keep # and % (.tex)" bash -c "pdftotext '$(pdf_path "$FIX/turns-verbatim.tex" light "$BUILD")' - | grep -qF '# a comment-looking first line' && pdftotext '$(pdf_path "$FIX/turns-verbatim.tex" light "$BUILD")' - | grep -qF '100% done ~ ^ & _'"
refs_resolved() { local t; t="$(pdftotext "$1" -)" || return 1
  grep -q "Pandoc User" <<<"$t" && ! grep -qF '[?]' <<<"$t" && ! grep -qF '@pandoc' <<<"$t"; }
check "references (.tex, bibtex)" compile_tex "$FIX/refs.tex" light "$BUILD"
check "references resolved (.tex)" refs_resolved "$(pdf_path "$FIX/refs.tex" light "$BUILD")"
check "tall box finishes" compile_tex "$FIX/article-tall-finishes.tex" light "$BUILD"
check "tall content fits" compile_tex "$FIX/article-tall-fits.tex" light "$BUILD"
check "tall content inside page" python3 -I "$REPO/tests/check_bbox.py" "$(pdf_path "$FIX/article-tall-fits.tex" light "$BUILD")"
check "sidenote on its mark line" python3 -I "$REPO/tests/check_bbox.py" \
  "$(pdf_path "$FIX/article-layout.tex" light "$BUILD")" --align row. SN-1

# ── Task 4: blocks I ──
blocks1_pages() { local n; n=$(pdfinfo "$1" | awk '/^Pages:/{print $2}'); (( n >= 3 )); }
blocks1_label() { pdftotext -f 1 -l 1 "$1" - | grep -q 'NOTES.md · 210 tokens'; }
for mode in light dark print; do
  check "blocks-1 [$mode]" compile_tex "$FIX/blocks-1.tex" "$mode" "$BUILD"
  check "blocks-1 pages>=3 [$mode]" blocks1_pages "$(pdf_path "$FIX/blocks-1.tex" "$mode" "$BUILD")"
  check "blocks-1 label [$mode]" blocks1_label "$(pdf_path "$FIX/blocks-1.tex" "$mode" "$BUILD")"
done

# ── Task 5: blocks II ──
print_brackets()   { local t; t="$(pdftotext "$1" -)"; grep -qF '[-' <<<"$t" && grep -qF '+]' <<<"$t"; }
no_brackets()      { local t; t="$(pdftotext "$1" -)" || return 1; ! grep -qF '[-' <<<"$t"; }
for mode in light dark print; do
  check "blocks-2 [$mode]" compile_tex "$FIX/blocks-2.tex" "$mode" "$BUILD"
  check "blocks-2 bbox [$mode]" python3 -I "$REPO/tests/check_bbox.py" \
    "$(pdf_path "$FIX/blocks-2.tex" "$mode" "$BUILD")"
done
mono_operators_kept() { local t; t="$(pdftotext "$1" -)" || return 1; grep -qF '==' <<<"$t" && grep -qF '||' <<<"$t"; }
check "mono keeps == and || as text" mono_operators_kept "$(pdf_path "$FIX/blocks-2.tex" light "$BUILD")"
check "blocks-2 print shows [- +]" print_brackets "$(pdf_path "$FIX/blocks-2.tex" print "$BUILD")"
check "blocks-2 light hides [-"    no_brackets    "$(pdf_path "$FIX/blocks-2.tex" light "$BUILD")"

# ── Task 6: Beamer theme ──
deck_shape() {  # 10 pages, 16:9 at 160 x 90 mm
  local info; info="$(pdfinfo "$1")" || return 1
  grep -q '^Pages: *10$' <<<"$info" && grep -q 'Page size: *453.54 x 255.12 pts' <<<"$info"
}
deck_fonts() { local f; f="$(pdffonts "$1")"; grep -q Pretendard <<<"$f" && grep -qi NotoSerif <<<"$f"; }
agenda_leaders() { pdftotext -f 2 -l 2 "$1" - | grep -qE '(\. ?){6}'; }
for mode in light dark print; do
  check "deck [$mode]"       compile_tex "$FIX/deck.tex" "$mode" "$BUILD"
  check "deck shape [$mode]" deck_shape "$(pdf_path "$FIX/deck.tex" "$mode" "$BUILD")"
  check "deck fonts [$mode]" deck_fonts "$(pdf_path "$FIX/deck.tex" "$mode" "$BUILD")"
  check "deck agenda leaders [$mode]" agenda_leaders "$(pdf_path "$FIX/deck.tex" "$mode" "$BUILD")"
  check "deck bbox [$mode]"  python3 -I "$REPO/tests/check_bbox.py" "$(pdf_path "$FIX/deck.tex" "$mode" "$BUILD")"
done

# ── Cover: page one and the title slide (refined grid) ──
for mode in light dark print; do
  check "cover article [$mode]" python3 -I "$REPO/tests/check_cover.py" article \
    "$(pdf_path "$FIX/article-layout.tex" "$mode" "$BUILD")" --title "기호와" --series TEST \
    --metrics "-12%" "+9" "2.1×" "0.3"
  check "cover slide [$mode]" python3 -I "$REPO/tests/check_cover.py" deck \
    "$(pdf_path "$FIX/deck.tex" "$mode" "$BUILD")" --series Test fixture --author Author --repository github.com/example/latex-hanji
done
for f in article-cover-metrics-only article-cover-abstract-only; do
  check "$f" compile_tex "$FIX/$f.tex" light "$BUILD"
  check "$f inside page, no overprint" python3 -I "$REPO/tests/check_bbox.py" "$(pdf_path "$FIX/$f.tex" light "$BUILD")" --no-overlap
done
check "cover metrics only" python3 -I "$REPO/tests/check_cover.py" article \
  "$(pdf_path "$FIX/article-cover-metrics-only.tex" light "$BUILD")" --title Metrics --series TEST
check "cover abstract only" python3 -I "$REPO/tests/check_cover.py" article \
  "$(pdf_path "$FIX/article-cover-abstract-only.tex" light "$BUILD")" --title An --series TEST

# ── Licence: page one names one only when the document sets it ──
check "no licence unless set" bash -c "! pdftotext -f 1 -l 1 '$(pdf_path "$FIX/article-minimal.tex" light "$BUILD")' - | grep -qi licen"
check "licence when set" bash -c "pdftotext -f 1 -l 1 '$(pdf_path "$FIX/article-layout.tex" light "$BUILD")' - | grep -qi license \
  && pdftotext -f 1 -l 1 '$(pdf_path "$FIX/article-layout.tex" light "$BUILD")' - | grep -q MIT"

# ── Task 7: samples ──
EX="$REPO/examples"
says_illustrative() { pdftotext "$1" - | grep -qi 'illustrative'; }
EXB="$BUILD/examples"
for mode in light dark print; do
  for doc in article deck; do
    check "example $doc [$mode]" compile_tex "$EX/$doc.tex" "$mode" "$EXB"
    check "example $doc bbox [$mode]" python3 -I "$REPO/tests/check_bbox.py" "$(pdf_path "$EX/$doc.tex" "$mode" "$EXB")"
    check "example $doc illustrative [$mode]" says_illustrative "$(pdf_path "$EX/$doc.tex" "$mode" "$EXB")"
  done
done

# ── Task 8: Markdown via pandoc ──
md_to_tex() {  # md_to_tex MD TEMPLATE OUT_TEX [pandoc args...]
  local md="$1" tpl="$2" out="$3"; shift 3
  mkdir -p "$(dirname "$out")"; out="$(cd "$(dirname "$out")" && pwd)/$(basename "$out")"
  # Same as hanji-export: from the file's folder (relative bibliography), with citeproc.
  (cd "$(dirname "$md")" && pandoc "$(basename "$md")" -s --template "$REPO/pandoc/$tpl" \
    --lua-filter "$REPO/pandoc/hanji-blocks.lua" --citeproc \
    --from markdown+fenced_divs+bracketed_spans "$@" -o "$out")
}
md_has_blocks() { local t; t="$(pdftotext "$1" -)" || return 1
  grep -q 'STYLE.md' <<<"$t" && grep -q 'USER' <<<"$t"; }
md_preamble_clean() {  # generated preamble must not name literal colours
  [[ -f "$1" ]] && ! sed -n '1,/\\begin{document}/p' "$1" | grep -nwE 'white|black|gray|grey'; }
if command -v pandoc >/dev/null; then
  MDB="$BUILD/md"
  check "md article → tex" md_to_tex "$EX/article.md" hanji-article.latex "$MDB/article-md.tex"
  check "md deck → tex"    md_to_tex "$EX/deck.md" hanji-beamer.latex "$MDB/deck-md.tex" -t beamer --slide-level 2
  for mode in light dark; do
    check "md article [$mode]" compile_tex "$MDB/article-md.tex" "$mode" "$MDB"
    check "md deck [$mode]"    compile_tex "$MDB/deck-md.tex" "$mode" "$MDB"
    check "md article blocks [$mode]" md_has_blocks "$(pdf_path "$MDB/article-md.tex" "$mode" "$MDB")"
    check "md deck bbox [$mode]" python3 -I "$REPO/tests/check_bbox.py" "$(pdf_path "$MDB/deck-md.tex" "$mode" "$MDB")"
  done
  check "md preamble has no literal colours" md_preamble_clean "$MDB/article-md.tex"
  check "md assistant badge" bash -c "pdftotext '$(pdf_path "$MDB/article-md.tex" light "$MDB")' - | grep -q ASSISTANT"
else
  echo "  WARNING: pandoc not found — Markdown checks skipped" >&2
fi

# ── Dark mode: no ink may fall back to black (floats, notes, legends) ──
for pdf in article-layout-dark blocks-1-dark blocks-2-dark deck-dark examples/article-dark examples/deck-dark md/article-md-dark md/deck-md-dark; do
  [[ -f "$BUILD/$pdf.pdf" ]] || continue
  check "dark ink [$pdf]" python3 -I "$REPO/tests/check_dark.py" "$BUILD/$pdf.pdf"
done

# ── Task 9: hanji-export CLI (tex, md, org) ──
EXP="$BUILD/export"
export_one() {  # export_one INPUT OUT.pdf [args...]
  local in="$1" out="$2"; shift 2
  rm -f "$out"; "$REPO/bin/hanji-export" "$in" --output "$out" "$@" && [[ -s "$out" ]]
}
tree_state() { git -C "$REPO" status --porcelain --untracked-files=all -- examples tex pandoc emacs bin; }
TREE_BEFORE="$(tree_state)"
no_stray_files() { [[ "$(tree_state)" == "$TREE_BEFORE" ]]; }  # exports wrote nothing into the repo
check "export .tex"       export_one "$EX/article.tex" "$EXP/article-tex.pdf"
check "export .md"        export_one "$EX/article.md"  "$EXP/article-md.pdf"
check "export .md beamer" export_one "$EX/deck.md"     "$EXP/deck-md.pdf" --beamer
check "export .md without title" export_one "$FIX/notes-no-title.md" "$EXP/notes-no-title.pdf"
stray_sty_ignored() {  # a broken package in a subfolder of the input must not be picked up
  local d="$BUILD/stray"; rm -rf "$d"; mkdir -p "$d/sub"
  printf '\\errmessage{stray package used}\n' > "$d/sub/xcolor.sty"
  printf '# Stray\n\nText.\n' > "$d/in.md"
  export_one "$d/in.md" "$d/out.pdf"
}
check "export ignores packages in subfolders" stray_sty_ignored
check "export --mode overrides the file" bash -c "'$REPO/bin/hanji-export' '$FIX/article-explicit-light.tex' --mode dark --output '$EXP/explicit.pdf' >/dev/null && python3 -I '$REPO/tests/page_tone.py' '$EXP/explicit.pdf' dark"
check "turns keep commands (.md)" bash -c "'$REPO/bin/hanji-export' '$FIX/turns.md' --output '$EXP/turns-md.pdf' >/dev/null"
check "turns keep commands (.md) text" verbatim_turns "$EXP/turns-md.pdf"
check "turns on a slide (.md beamer)" bash -c "'$REPO/bin/hanji-export' '$FIX/turns-deck.md' --beamer --output '$EXP/turns-deck.pdf' >/dev/null && pdftotext '$EXP/turns-deck.pdf' - | grep -qF 'echo \${HOME}'"
check "turns keep commands (.org)" bash -c "'$REPO/bin/hanji-export' '$FIX/turns.org' --output '$EXP/turns-org.pdf' >/dev/null"
check "turns keep commands (.org) text" verbatim_turns "$EXP/turns-org.pdf"
check "export resolves references (.tex)" bash -c "'$REPO/bin/hanji-export' '$FIX/refs.tex' --output '$EXP/refs-tex.pdf' >/dev/null"
check "export references text (.tex)" refs_resolved "$EXP/refs-tex.pdf"
check "export resolves references (.md)" bash -c "'$REPO/bin/hanji-export' '$FIX/refs.md' --output '$EXP/refs-md.pdf' >/dev/null"
check "export references text (.md)" refs_resolved "$EXP/refs-md.pdf"
check "export [x]{.mark}" bash -c "'$REPO/bin/hanji-export' '$FIX/mark.md' --output '$EXP/mark.pdf' >/dev/null && pdftotext '$EXP/mark.pdf' - | grep -q 'marked words'"
check "export .org"       export_one "$EX/article.org" "$EXP/article-org.pdf"
check "export .org dark"  export_one "$EX/article.org" "$EXP/article-org-dark.pdf" --mode dark
check "org has blocks"    bash -c "pdftotext '$EXP/article-org.pdf' - | grep -q 'STYLE.md' && pdftotext '$EXP/article-org.pdf' - | grep -q ASSISTANT"
check "org keeps underscores" bash -c "pdftotext '$EXP/article-org.pdf' - | grep -q 'build_report'"
check "org subtitle not in header" bash -c "! pdftotext -f 2 -l 2 '$EXP/article-org.pdf' - | grep -q 'Org path'"
check "org dark ink"      python3 -I "$REPO/tests/check_dark.py" "$EXP/article-org-dark.pdf"
# A character the fonts lack still builds, as a box: hanji-export must say so, name the
# character and the font, and still write the PDF and exit 0.
export_lists_missing() {
  local err="$EXP/missing-glyphs.err"
  rm -f "$EXP/missing-glyphs.pdf"
  "$REPO/bin/hanji-export" "$FIX/missing-glyphs.md" --output "$EXP/missing-glyphs.pdf" >/dev/null 2>"$err" || return 1
  [[ -s "$EXP/missing-glyphs.pdf" ]] || return 1
  grep -q 'warning' "$err" \
    && grep -q '✅ (U+2705) in Noto Serif CJK KR$' "$err" \
    && grep -q '變 (U+8B8A) in Pretendard' "$err" \
    && grep -q '更 (U+66F4) in Pretendard' "$err" \
    && ! grep -q '/OT:' "$err"
}
export_quiet_when_complete() {  # every character printed: no warning
  local err="$EXP/mark-quiet.err"
  "$REPO/bin/hanji-export" "$FIX/mark.md" --output "$EXP/mark-quiet.pdf" >/dev/null 2>"$err" && ! grep -qi 'warning' "$err"
}
check "export lists missing characters" export_lists_missing
check "export quiet when every character prints" export_quiet_when_complete
check "no stray files"    no_stray_files

echo "total: $pass passed, $fail failed"
(( fail == 0 ))

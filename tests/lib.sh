# Shared helpers for tests/run.sh. Source, don't execute.
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD="$REPO/build/tests"
export TEXINPUTS="$REPO/tex//:${TEXINPUTS:-}"
# A runaway build fails after 120 s instead of hanging the suite.
HANJI_TIMEOUT=""
for t in timeout gtimeout; do command -v $t >/dev/null && { HANJI_TIMEOUT="$t 120"; break; }; done

# compile_tex FILE MODE OUTDIR — two XeLaTeX passes with -halt-on-error.
# Writes OUTDIR/<name>-<mode>.pdf. Fails on a TeX error or any
# "Missing character" (a glyph the font lacks, silently dropped otherwise).
compile_tex() {
  local file mode out job pass
  file="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; mode="$2"; out="$3"
  job="$(basename "${file%.tex}")-$mode"
  mkdir -p "$out"; out="$(cd "$out" && pwd)"
  rm -f "$out/$job.aux" "$out/$job.toc" "$out/$job.out"   # start fresh: no stale state
  local passes=2
  for pass in 1 2 3; do
    (( pass > passes )) && break
    if ! (cd "$(dirname "$file")" && $HANJI_TIMEOUT \
          xelatex -halt-on-error -interaction=nonstopmode -jobname="$job" \
          -output-directory="$out" "\\def\\HanjiMode{$mode}\\input{$file}") \
          >"$out/$job.pass$pass.txt" 2>&1; then
      grep -A3 '^!' "$out/$job.log" 2>/dev/null | head -12
      return 1
    fi
    # References: run BibTeX once after the first pass, then two more passes.
    if (( pass == 1 )) && grep -q '\\bibdata' "$out/$job.aux" 2>/dev/null; then
      (cd "$out" && BIBINPUTS="$(dirname "$file"):${BIBINPUTS:-}" bibtex "$job") \
        >"$out/$job.bibtex.txt" 2>&1 || { tail -5 "$out/$job.bibtex.txt"; return 1; }
      passes=3
    fi
  done
  if grep -q 'Missing character' "$out/$job.log"; then
    grep 'Missing character' "$out/$job.log" | sort -u | head -10
    return 1
  fi
}

# pdf_path FILE MODE OUTDIR — where compile_tex put the PDF.
pdf_path() { echo "$3/$(basename "${1%.tex}")-$2.pdf"; }

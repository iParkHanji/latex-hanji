# latex-hanji

An XeLaTeX article class and Beamer theme for writing up analyses of
**context engineering**: how an LLM agent's context (system prompts,
instruction files, skills, memory, tool results) is assembled, measured and
improved. The pages are built around the things such write-ups quote: long
prompt excerpts, transcript turns, before/after rewrites, and measurement
tables.

The look is **Hanji**, a warm paper-and-ink colour scheme with three modes:
`light` (warm paper), `dark` (espresso) and `print` (white paper, readable in
black and white).

| Article, light | Article, light | Article, dark |
|---|---|---|
| ![Article page 1](docs/images/article-light-p1.png) | ![Article page 3](docs/images/article-light-p3.png) | ![Article page 2, dark](docs/images/article-dark-p2.png) |

| Slides, light | Slides, dark |
|---|---|
| ![Title slide](docs/images/deck-light-01.png) | ![Transcript slide, dark](docs/images/deck-dark-05.png) |
| ![Prompt and takeaway slide](docs/images/deck-light-04.png) | ![Chart slide, dark](docs/images/deck-dark-10.png) |
| ![Before and after slide](docs/images/deck-light-07.png) | ![Chart slide](docs/images/deck-light-10.png) |

The images are rendered from [`examples/article.tex`](examples/article.tex)
and [`examples/deck.tex`](examples/deck.tex). Every number in them is
illustrative.

## Requirements

- XeLaTeX (tested with TeX Live 2026) and the packages it ships: kotex,
  tcolorbox, pgfplots, fvextra, ulem, titlesec, fancyhdr, marginfix, placeins.
- Fonts, all under the SIL Open Font License:
  [Noto Serif CJK KR](https://github.com/notofonts/noto-cjk),
  [Pretendard](https://github.com/orioncactus/pretendard),
  [Iosevka SS14](https://github.com/be5invis/Iosevka).
- Optional: [pandoc](https://pandoc.org) 3 for Markdown, Emacs with Org for `.org`.

Korean and English mix freely on the same line. Pretendard has no hanja, so
write 한글 in text set in Pretendard (prompt excerpts, callouts, user turns,
margin notes). Neither Noto Serif CJK KR nor Pretendard has emoji such as ✅;
Iosevka SS14 does. A character the fonts lack prints as a box, and
`hanji-export` lists each one with its font.

## Install

```sh
git clone https://github.com/iParkHanji/latex-hanji.git
cd latex-hanji
./install.sh          # links tex/ into your TEXMFHOME and bin/hanji-export into ~/.local/bin
```

## Use

**LaTeX**

```latex
\documentclass[light]{hanji-article}      % or dark, print
\title{Where a rule sits}
\subtitle{Placement, wording and compliance}
\author{Your Name}
\version{v0.1}
\addmetric{+31 pp}{clean diffs}
\abstracttext{One paragraph that opens the page.}
\begin{document}
\maketitle
...
\end{document}
```

```latex
\documentclass[aspectratio=169]{beamer}
\usetheme[dark]{hanji}
```

**Markdown** (pandoc) uses fenced divs and spans:

```markdown
::: {.prompt label="STYLE.md · 87 tokens"}
Keep diffs easy to review.
:::

Before formatting, [pass only the line ranges you changed]{.added}.
```

**Org** uses `#+latex_class: hanji-article` (or `hanji-beamer`) and special
blocks such as `#+begin_prompt`; load [`emacs/hanji-ox.el`](emacs/hanji-ox.el)
for the class definitions.

**One command** for all three:

```sh
hanji-export report.org                     # → report.pdf next to the input
hanji-export notes.md --mode dark
hanji-export talk.md --beamer --output slides.pdf
```

A LaTeX error stops the build and is printed. A character the fonts lack does
not stop it: the PDF is written, and `hanji-export` prints a warning on stderr
naming each such character and its font, for example
`✅ (U+2705) in Noto Serif CJK KR`.

## Environments

| Name | What it is |
|---|---|
| `prompt[label]` | A quoted prompt or instruction file on brighter paper; may run for pages |
| `userturn`, `assistantturn`, `toolcall`, `toolresult[badge={…}]` | Transcript turns, distinct by badge shape and rule style; tool turns are verbatim (Beamer: `[fragile]` frame) |
| `comparison` with `before[label]` and `after[label]` | Side-by-side rewrite |
| `\removed{…}`, `\added{…}` | Diff marks; bracketed in `print` mode |
| `finding[title]`, `caveat[title]`, `method[title]` | Callouts |
| `hanjicode[label]`, `hanjicode*[label]` | Code block; starred has line numbers |
| `\sparkbar[width]{value}{max}` | Small bar for a table cell |
| column type `N` | Right-aligned number in Iosevka |
| `\sidenote{…}`, `\margintext{…}` | Notes in the margin column (article) |
| `hanjitable{caption}{label}`, `hanjifigure{caption}{label}` | Floats with the caption in the margin; starred forms run full width |
| `cycle list name=hanji` | pgfplots colours from the palette (the default) |
| `\agendaframe`, `\sectionthesis{…}`, `withtakeaway{…}`, `\highlightframe{…}{…}`, `\chartframe{…}{…}{…}`, `\closingframe{…}` | Slide types (Beamer) |

Page-one metadata in the article: `\series`, `\subtitle`, `\version`,
`\license`, `\shorttitle`, `\addmeta{key}{value}`, `\addmetric{value}{label}`
(up to four), `\abstracttext`. There is no default licence: page one names
one only when `\license{…}` is given.

Charts: draw them with dark ink for `light` and `print` documents and light ink
for `dark` ones, and save them with a transparent background so they take the
page colour; a chart saved on opaque white shows as a white box on the paper
page. The [Hanji colorscheme suite](https://github.com/iParkHanji/colorscheme-hanji)'s
`gghanji` (R) and `hanji-mplstyle` (Python) save transparent charts by default.

## Tests

```sh
bash tests/run.sh
```

It compiles every fixture and sample in every mode and checks:
- contrast (WCAG AA for every text colour on its background),
- page geometry, and that nothing runs off the page,
- missing glyphs,
- that dark mode never falls back to black ink,
- the Markdown and Org paths.

## Licence

MIT, © 2026 Kay Park. See [LICENSE](LICENSE). The fonts keep their own
licences and are not included.

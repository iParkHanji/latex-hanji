% hanji-article.cls — the Hanji article class ("교본" design).
%
%   \documentclass[light|dark|print]{hanji-article}      (default: light)
%
% A4, a 120 mm text column with a 43 mm margin column for sidenotes, captions
% and the page-one metadata ledger. Colours come only from hanji-colors.sty.
\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{hanji-article}[2026/11/23 v0.1 Hanji article class]

\def\hanji@modeopt{light}
\DeclareOption{light}{\def\hanji@modeopt{light}}
\DeclareOption{dark}{\def\hanji@modeopt{dark}}
\DeclareOption{print}{\def\hanji@modeopt{print}}
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{article}}
\ProcessOptions\relax
% A predefined \HanjiMode (set by hanji-export --mode) wins over the option.
\@ifundefined{HanjiMode}{}{\edef\hanji@modeopt{\HanjiMode}}
\LoadClass[a4paper]{article}

% ── Packages (Org's [NO-DEFAULT-PACKAGES] relies on this list) ─────────────
\RequirePackage[\hanji@modeopt]{hanji-colors}
\RequirePackage{hanji-fonts}
\RequirePackage[a4paper,
  left=22mm, textwidth=120mm,
  marginparsep=7mm, marginparwidth=43mm,
  top=24mm, bottom=24mm,
  headheight=14pt, headsep=8mm, footskip=12mm]{geometry}
\RequirePackage{graphicx}
\RequirePackage{longtable}
\RequirePackage{booktabs}
\RequirePackage{wrapfig}
\RequirePackage{rotating}
\RequirePackage[normalem]{ulem}
\RequirePackage{amsmath}
\RequirePackage{amssymb}
\RequirePackage{capt-of}
\RequirePackage{tikz}
\RequirePackage{pgfplots}
\pgfplotsset{compat=1.18}
\RequirePackage[most]{tcolorbox}
% fvextra loads lineno, which replaces LaTeX's output routine; then any box
% taller than a page makes XeLaTeX loop until 65,536 pages. fvextra never
% uses lineno, so mark it as loaded. (A document cannot load lineno itself.)
\@ifpackageloaded{lineno}{}{\@namedef{ver@lineno.sty}{1900/01/01 (kept out by hanji)}}
\RequirePackage{fvextra}
\RequirePackage{lastpage}
\RequirePackage{refcount}
\RequirePackage{fancyhdr}
\RequirePackage{titlesec}
\RequirePackage{caption}
\RequirePackage{marginfix}
\RequirePackage[section]{placeins}% floats never cross a \section
\RequirePackage{hyperref}
\hypersetup{colorlinks=true, linkcolor=hanjiAccent, urlcolor=hanjiAccent,
  citecolor=hanjiAccent, filecolor=hanjiAccent}

% ── Type sizes: body 10.5/16.8 pt ─────────────────────────────────────────
\renewcommand\normalsize{%
  \@setfontsize\normalsize{10.5pt}{16.8pt}%
  \abovedisplayskip 8pt plus 2pt minus 4pt
  \abovedisplayshortskip 0pt plus 2pt
  \belowdisplayshortskip 4pt plus 2pt minus 2pt
  \belowdisplayskip \abovedisplayskip
  \let\@listi\@listI}
\renewcommand\small{\@setfontsize\small{9.5pt}{14.5pt}}
\renewcommand\footnotesize{\@setfontsize\footnotesize{8.5pt}{12.5pt}}
\renewcommand\scriptsize{\@setfontsize\scriptsize{7.5pt}{10pt}}
\normalsize
\setlength\parindent{0pt}
\setlength\parskip{0.55em plus 0.2em}

% Full measure: text column + gap + margin column (170 mm).
\newlength\hanjifullwidth
\setlength\hanjifullwidth{\dimexpr\textwidth+\marginparsep+\marginparwidth\relax}

% Ink is also made the *default* colour: floats, margin notes and footnotes
% reset to \default@color, which LaTeX otherwise captures as black.
\AtBeginDocument{\pagecolor{hanjiPage}\color{hanjiInk}\let\default@color\current@color}

% ── Metadata ──────────────────────────────────────────────────────────────
\def\hanji@subtitle{}   \newcommand\subtitle[1]{\def\hanji@subtitle{#1}}
\def\hanji@series{}     \newcommand\series[1]{\def\hanji@series{#1}}
\def\hanji@version{}    \newcommand\version[1]{\def\hanji@version{#1}}
% No default licence: a document's licence is its author's to state, so page one
% names one only when \license{...} is given.
\def\hanji@license{}    \newcommand\license[1]{\def\hanji@license{#1}}
% A document may have no \title (notes, exports without YAML): default to
% empty instead of LaTeX's "No \title given" error.
\def\@title{}
\def\hanji@shorttitle{\@title}
\newcommand\shorttitle[1]{\def\hanji@shorttitle{#1}}
\def\hanji@abstract{}   \newcommand\abstracttext[1]{\def\hanji@abstract{#1}}
\def\hanji@meta{}
\newcommand\addmeta[2]{\g@addto@macro\hanji@meta{\hanji@ledgerrow{#1}{#2}}}
\newcount\hanji@metriccount
\def\hanji@metrics{}
\newcommand\addmetric[2]{%
  \global\advance\hanji@metriccount\@ne
  \ifnum\hanji@metriccount>4
    \ClassError{hanji-article}{\string\addmetric: at most 4 metrics}%
      {The page-one strip holds at most 4 metrics. Remove the extra one.}%
  \fi
  \g@addto@macro\hanji@metrics{\hanji@metric{#1}{#2}}}

% ── Fonts for small furniture ─────────────────────────────────────────────
\newcommand\hanji@label{\hanjimono\fontsize{6.5pt}{8pt}\selectfont}
\newcommand\hanji@chrome{\fontsize{8.5pt}{11pt}\selectfont\color{hanjiInkSubtle}}
\newcommand\hanji@footfont{\hanjimono\fontsize{8pt}{10pt}\selectfont\color{hanjiInkSubtle}}
\newcommand\hanji@marginfont{%
  \raggedright\hanjisans\fontsize{8.5pt}{12.5pt}\selectfont\color{hanjiInkDim}}

% ── Headings ──────────────────────────────────────────────────────────────
\titleformat{\section}
  {\hanjiserif\bfseries\fontsize{15pt}{21pt}\selectfont\color{hanjiInk}}
  {{\hanjimono\mdseries\fontsize{11pt}{21pt}\selectfont\color{hanjiAccent}%
    §\,\two@digits{\value{section}}}}
  {0.7em}{}
  [{\color{hanjiRule}\titlerule[0.4pt]}]
\titlespacing*{\section}{0pt}{1.6em plus 0.3em}{0.9em}
\titleformat{\subsection}
  {\hanjiserifsemibold\fontsize{12.5pt}{18pt}\selectfont\color{hanjiInk}}
  {{\hanjimono\fontsize{10pt}{18pt}\selectfont\color{hanjiInkSubtle}\thesubsection}}
  {0.7em}{}
\titlespacing*{\subsection}{0pt}{1.2em plus 0.2em}{0.4em}
\titleformat{\subsubsection}
  {\hanjisanssemibold\fontsize{10.5pt}{15pt}\selectfont\color{hanjiInkDim}}
  {}{0pt}{}
\titlespacing*{\subsubsection}{0pt}{1em plus 0.2em}{0.2em}
\renewcommand\sectionmark[1]{\markright{§\,\two@digits{\value{section}}\quad #1}}
\renewcommand\subsectionmark[1]{}

% ── Running header and footer ─────────────────────────────────────────────
\newcommand\hanji@padpage[1]{\two@digits{#1}}
\newcommand\hanji@footleft{%
  \hanji@footfont
  \ifx\hanji@version\@empty\else REV~\hanji@version\ifx\@date\@empty\else~·~\fi\fi
  \@date}
\newcommand\hanji@footright{%
  \hanji@footfont
  \hanji@padpage{\value{page}}~/~\hanji@padpage{\getpagerefnumber{LastPage}}}
\pagestyle{fancy}
\fancyhf{}
\fancyheadoffset[R]{\dimexpr\marginparsep+\marginparwidth\relax}
\fancyfootoffset[R]{\dimexpr\marginparsep+\marginparwidth\relax}
\fancyhead[L]{\hanji@chrome\hanjiserif\itshape\hanji@shorttitle}
\fancyhead[R]{\hanji@chrome\hanjisans\rightmark}
\fancyfoot[L]{\hanji@footleft}
\fancyfoot[R]{\hanji@footright}
\renewcommand\headrulewidth{0.3pt}
\renewcommand\footrulewidth{0pt}
\renewcommand\headrule{{\color{hanjiRule}%
  \hrule\@height\headrulewidth\@width\headwidth\vskip-\headrulewidth}}
\fancypagestyle{hanjifirst}{%
  \fancyhf{}%
  \renewcommand\headrulewidth{0pt}%
  \fancyfoot[L]{\hanji@footleft}%
  \fancyfoot[R]{\hanji@footright}}
\fancypagestyle{plain}{%
  \fancyhf{}%
  \renewcommand\headrulewidth{0pt}%
  \fancyfoot[L]{\hanji@footleft}%
  \fancyfoot[R]{\hanji@footright}}

% ── Page-one title block ──────────────────────────────────────────────────
% The ledger runs in two columns, so it is about as tall as the title beside it.
\newcount\hanji@ledgercell
\newlength\hanji@cellwidth
\newcommand\hanji@ledgerrow[2]{%
  \global\advance\hanji@ledgercell\@ne
  \ifodd\hanji@ledgercell\noindent\else\hfill\fi
  \begin{minipage}[t]{\hanji@cellwidth}\raggedright
    {\hanji@label\color{hanjiInkSubtle}\MakeUppercase{#1}\par}%
    {\hanjimono\fontsize{8pt}{11pt}\selectfont\color{hanjiInk}#2\par}%
  \end{minipage}%
  \ifodd\hanji@ledgercell\else\par\vspace{2.2mm}\fi}
% Metrics: a row across the text column (no abstract) ...
\newcommand\hanji@metric[2]{%
  \begin{minipage}[t]{0.24\linewidth}\raggedright
    {\hanjimono\fontsize{13pt}{16pt}\selectfont\color{hanjiBlueOnSurface}#1\par}%
    {\hanji@label\color{hanjiInkSubtle}#2\par}%
  \end{minipage}\hfill}
% ... or a two-by-two grid in the margin column, beside the abstract.
\newcount\hanji@metriccell
\newlength\hanji@textcol  % the text column, kept: a minipage resets \textwidth
\newcommand\hanji@gridmetric[2]{%
  \global\advance\hanji@metriccell\@ne
  \ifodd\hanji@metriccell
    \ifnum\hanji@metriccell>\@ne
      \par\vspace{2mm}{\color{hanjiRule}\hrule height 0.3pt}\vspace{2mm}%
    \fi
    \noindent
  \else
    \hfill{\color{hanjiRule}\vrule width 0.3pt}\hspace{2.5mm}%
  \fi
  \begin{minipage}[t]{\hanji@cellwidth}\raggedright
    {\hanjimono\fontsize{13pt}{16pt}\selectfont\color{hanjiBlueOnSurface}#1\par}%
    {\hanji@label\color{hanjiInkSubtle}#2\par}%
  \end{minipage}}
\renewcommand\maketitle{%
  \thispagestyle{hanjifirst}%
  \begingroup
  \noindent\makebox[\textwidth][l]{%
    \begin{tikzpicture}
      \fill[hanjiRule] (0,0) rectangle (\hanjifullwidth,0.4pt);
      \fill[hanjiAccent] (0,0) rectangle (\textwidth,2pt);
    \end{tikzpicture}}\par
  \vspace{6mm}%
  \noindent\makebox[\textwidth][l]{%
    \begin{minipage}[t]{\textwidth}\vspace{0pt}\raggedright
      \ifx\hanji@series\@empty\else
        {\hanjimono\fontsize{8pt}{10pt}\selectfont\color{hanjiAccent}%
         \MakeUppercase{\hanji@series}\par}\vspace{3mm}%
      \fi
      {\hanjiserif\bfseries\fontsize{24pt}{31pt}\selectfont\color{hanjiInk}\@title\par}%
      \ifx\hanji@subtitle\@empty\else
        \vspace{2.5mm}%
        {\hanjiserif\fontsize{13pt}{19pt}\selectfont\color{hanjiInkDim}\hanji@subtitle\par}%
      \fi
    \end{minipage}%
    \hspace{\marginparsep}%
    \begin{minipage}[t]{\marginparwidth}\vspace{0pt}
      \begin{tcolorbox}[blanker, left=3mm, width=\marginparwidth,
          borderline west={0.4pt}{0pt}{hanjiRule}]
        \raggedright
        \setlength\hanji@cellwidth{\dimexpr(\linewidth-3mm)/2\relax}%
        \global\hanji@ledgercell\z@
        \ifx\@author\@empty\else\hanji@ledgerrow{Author}{{\def\and{\par}\@author}}\fi
        \ifx\hanji@version\@empty\else\hanji@ledgerrow{Version}{\color{hanjiAccent}\hanji@version}\fi
        \ifx\@date\@empty\else\hanji@ledgerrow{Date}{\@date}\fi
        \ifx\hanji@license\@empty\else\hanji@ledgerrow{License}{\hanji@license}\fi
        \hanji@meta
        \ifodd\hanji@ledgercell\par\fi
      \end{tcolorbox}
    \end{minipage}}\par
  \ifnum\hanji@metriccount>0 \def\hanji@hasstrip{}\fi
  \ifx\hanji@abstract\@empty\else\def\hanji@hasstrip{}\fi
  \@ifundefined{hanji@hasstrip}{}{%
    \vspace{6mm}%
    % The fill bleeds 4 mm past the columns on both sides; inside, the abstract
    % keeps to the text column and the metrics to the margin column.
    \setlength\hanji@textcol{\textwidth}%
    \noindent\makebox[\textwidth][l]{\hspace*{-4mm}\begin{minipage}{\dimexpr\hanjifullwidth+8mm\relax}%
    \begin{tcolorbox}[enhanced, sharp corners, boxrule=0pt, frame hidden, boxsep=0pt,
        colback=hanjiSurface, coltext=hanjiInk, code={\hanji@surfacelinks},
        borderline north={0.5pt}{0pt}{hanjiRule},
        borderline south={0.5pt}{0pt}{hanjiRule},
        left=4mm, right=4mm, top=3mm, bottom=3mm]
      \ifx\hanji@abstract\@empty
        \begin{minipage}[t]{\hanji@textcol}\noindent\hanji@metrics\par\end{minipage}%
      \else
        \begin{minipage}[t]{\hanji@textcol}\vspace{0pt}%
          {\hanji@label\color{hanjiInkSubtle}ABSTRACT\par}\vspace{1.5mm}%
          {\hanjiserif\fontsize{10pt}{16pt}\selectfont\hanji@abstract\par}%
        \end{minipage}%
        \ifnum\hanji@metriccount>0
          \hspace{\marginparsep}%
          \begin{minipage}[t]{\marginparwidth}\vspace{0pt}%
            \begin{tcolorbox}[blanker, left=3mm, width=\marginparwidth,
                borderline west={0.4pt}{0pt}{hanjiRule}]
              \setlength\hanji@cellwidth{\dimexpr(\linewidth-3mm)/2\relax}%
              \global\hanji@metriccell\z@
              \let\hanji@metric\hanji@gridmetric
              \hanji@metrics\par
            \end{tcolorbox}%
          \end{minipage}%
        \fi
      \fi
    \end{tcolorbox}\end{minipage}}}%
  \vspace{4mm}%
  \endgroup}

% ── Margin notes ──────────────────────────────────────────────────────────
% \sidenote{text}: numbered note in the margin column. Inside boxes, where
% \marginpar cannot work, it falls back to a footnote.
\newcounter{sidenote}
\newcommand\sidenote[1]{%
  \ifinner
    \footnote{#1}%
  \else
    \refstepcounter{sidenote}%
    \textsuperscript{\hanjimono\color{hanjiAccent}\thesidenote}%
    \marginpar{\hanji@marginfont
      \textsuperscript{\hanjimono\color{hanjiAccent}\thesidenote}\,#1}%
  \fi}
\newcommand\margintext[1]{\ifinner\else\marginpar{\hanji@marginfont #1}\fi}

% ── Captions and floats ───────────────────────────────────────────────────
\DeclareCaptionFont{hanjilabel}{\hanjimono\color{hanjiAccent}}
\DeclareCaptionFont{hanjitext}{\hanjisans\color{hanjiInkDim}}
\captionsetup{font=footnotesize, labelfont=hanjilabel, textfont=hanjitext,
  labelsep=colon, justification=raggedright, singlelinecheck=false}
\newsavebox\hanji@floatbox
% hanjifigure/hanjitable (and the starred, full-width forms) are in-flow
% blocks, placed where they are written. Each reserves its stretch of the
% margin column (marginfix's \blockmargin), so margin notes are pushed past
% the margin caption instead of overprinting it.
\newcommand\hanji@margincaption[1]{% #1 caption type
  \begin{minipage}[t]{\marginparwidth}\vspace{0pt}%
    \captionsetup{type=#1, skip=0pt}\caption{\hanji@cap}\label{\hanji@lab}%
  \end{minipage}}
% #1 type (figure/table), #2 caption, #3 label
\newcommand\hanji@beginmargin[3]{%
  \def\hanji@cap{#2}\def\hanji@lab{#3}%
  \par\addvspace{1.2em}\blockmargin
  \begin{lrbox}{\hanji@floatbox}\begin{minipage}[t]{\textwidth}\vspace{0pt}\centering}
\newcommand\hanji@endmargin[1]{%
  \end{minipage}\end{lrbox}%
  \noindent\makebox[\textwidth][l]{%
    \usebox\hanji@floatbox\hspace{\marginparsep}\hanji@margincaption{#1}}%
  \par\unblockmargin\addvspace{1.2em}}
\newcommand\hanji@beginwide[3]{%
  \def\hanji@cap{#2}\def\hanji@lab{#3}%
  \par\addvspace{1.2em}\blockmargin
  \begin{lrbox}{\hanji@floatbox}\begin{minipage}{\hanjifullwidth}\centering}
\newcommand\hanji@endwide[1]{%
  \captionsetup{type=#1}\caption{\hanji@cap}\label{\hanji@lab}%
  \end{minipage}\end{lrbox}%
  \noindent\makebox[\textwidth][l]{\usebox\hanji@floatbox}%
  \par\unblockmargin\addvspace{1.2em}}
\newenvironment{hanjifigure}[2]
  {\hanji@beginmargin{figure}{#1}{#2}}{\hanji@endmargin{figure}}
\newenvironment{hanjitable}[2]
  {\hanji@beginmargin{table}{#1}{#2}}{\hanji@endmargin{table}}
\newenvironment{hanjifigure*}[2]
  {\hanji@beginwide{figure}{#1}{#2}}{\hanji@endwide{figure}}
\newenvironment{hanjitable*}[2]
  {\hanji@beginwide{table}{#1}{#2}}{\hanji@endwide{table}}

% ── Tables, lists, footnotes ──────────────────────────────────────────────
\setlength\heavyrulewidth{1.2pt}
\setlength\lightrulewidth{0.5pt}
\renewcommand\labelitemi{{\color{hanjiAccent}\textbullet}}
\renewcommand\labelitemii{{\color{hanjiInkSubtle}–}}
\renewcommand\labelitemiii{{\color{hanjiInkSubtle}·}}
\renewcommand\footnoterule{%
  \kern-3pt{\color{hanjiRule}\hrule\@width 0.3\textwidth\@height 0.4pt}\kern 2.6pt}

% ── Bibliography: IEEE order unless the document picks a style ───────────
\newif\ifhanji@bibstyle
\let\hanji@bibliographystyle\bibliographystyle
\renewcommand\bibliographystyle[1]{\global\hanji@bibstyletrue\hanji@bibliographystyle{#1}}
\AtEndDocument{\ifhanji@bibstyle\else\hanji@bibliographystyle{ieeetr}\fi}

% ── Content blocks shared with the Beamer theme ──
\RequirePackage{hanji-blocks}

\endinput

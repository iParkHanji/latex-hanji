#!/usr/bin/env python3
"""Check the page-one cover of a hanji article, or the title slide of a deck.

Usage:
  check_cover.py article PDF --title WORD --series WORD [--metrics V ...]
  check_cover.py deck PDF --series TEXT --author WORD --repository TEXT

article: on page 1 the abstract stays inside the 120 mm text column and starts
  on the title's left edge; the metric values sit in the 43 mm margin column;
  the ledger runs in two columns (AUTHOR beside VERSION) and starts level with
  the series line.
deck: on slide 1 the series text appears once, the author and the repository
  appear in the right-hand panel, and the panel's first label is level with
  the series line.
Positions come from `pdftotext -bbox`. Exit 0 when every rule holds.
"""
import subprocess
import sys
import xml.etree.ElementTree as ET

MM = 72 / 25.4
NS = "{http://www.w3.org/1999/xhtml}"
TEXT_LEFT, TEXT_RIGHT, MARGIN_LEFT = 22 * MM, 142 * MM, 149 * MM


def page_words(pdf: str, page: int):
    xhtml = subprocess.run(["pdftotext", "-bbox", "-f", str(page), "-l", str(page), pdf, "-"],
                           check=True, capture_output=True, text=True).stdout
    p = next(ET.fromstring(xhtml).iter(NS + "page"))
    words = [((w.text or "").replace("−", "-"), *(float(w.get(k)) for k in ("xMin", "yMin", "xMax", "yMax")))
             for w in p.iter(NS + "word")]
    return float(p.get("width")), words


def first(words, text):
    for w in words:
        if w[0] == text:
            return w
    raise SystemExit(f"word not found on the page: {text!r}")


def check_article(pdf: str, title: str, series: str, metrics: list[str]) -> list[str]:
    _, words = page_words(pdf, 1)
    bad = []
    t, s = first(words, title), first(words, series)
    head = [w for w in words if w[0] == "ABSTRACT"]
    below = head[0][2] if head else min((w[2] for w in words if w[0].startswith("§")), default=1e9)
    labels = sorted((w for w in words if w[1] >= MARGIN_LEFT - MM and w[2] < below
                     and w[0].isalpha() and w[0].isupper() and len(w[0]) > 2), key=lambda w: (w[2], w[1]))
    if len(labels) >= 2 and (abs(labels[0][2] - labels[1][2]) > 1 or labels[0][1] == labels[1][1]):
        bad.append(f"ledger is not in two columns: {labels[1][0]} is not beside {labels[0][0]}")
    if labels and abs(labels[0][2] - s[2]) > 1.5:
        bad.append(f"ledger starts {abs(labels[0][2] - s[2]):.1f} pt off the series line")
    if head:
        top = head[0][2]
        end = min((w[2] for w in words if w[0].startswith("§") and w[2] > top), default=1e9)
        body = [w for w in words if top < w[2] < end and w[1] < TEXT_RIGHT and w[0] not in metrics]
        wide = [w[0] for w in body if w[3] > TEXT_RIGHT + 0.5 * MM]
        if wide:
            bad.append(f"abstract runs past the text column: {wide[:5]}")
        left = min(w[1] for w in body)
        if abs(left - t[1]) > 1:
            bad.append(f"abstract starts {(left - t[1]) / MM:+.2f} mm from the title's left edge")
        for m in metrics:
            if first(words, m)[1] < MARGIN_LEFT - 0.5 * MM:
                bad.append(f"metric {m!r} is not in the margin column")
    return bad


def check_deck(pdf: str, series: str, author: str, repository: str) -> list[str]:
    width, words = page_words(pdf, 1)
    text = " ".join(w[0] for w in words).lower()
    bad = []
    if text.count(series.lower()) != 1:
        bad.append(f"series {series!r} appears {text.count(series.lower())} times on the title slide")
    panel = 0.7 * width
    if not any(w[0] == author and w[1] >= panel for w in words):
        bad.append(f"author {author!r} is not in the right-hand panel")
    if repository not in "".join(w[0] for w in words if w[1] >= panel):
        bad.append(f"repository {repository!r} is not in the right-hand panel")
    labels = [w for w in words if w[1] >= panel and w[0].isupper() and len(w[0]) > 2]
    kicker = first(words, series.split()[0].upper())
    if not labels or abs(min(w[2] for w in labels) - kicker[2]) > 2:
        bad.append("the panel's first label is not level with the series line")
    return bad


def main(argv: list[str]) -> int:
    if len(argv) < 2 or argv[0] not in ("article", "deck"):
        print(__doc__)
        return 2
    kind, pdf, opts, key = argv[0], argv[1], {}, None
    for a in argv[2:]:
        if a.startswith("--"):
            key = a[2:]; opts[key] = []
        else:
            opts[key].append(a)
    if kind == "article":
        bad = check_article(pdf, opts["title"][0], opts["series"][0], opts.get("metrics", []))
    else:
        bad = check_deck(pdf, " ".join(opts["series"]), opts["author"][0], opts["repository"][0])
    for b in bad:
        print("FAIL", b)
    print(f"check_cover {kind}: {len(bad)} problems")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

#!/usr/bin/env python3
"""Fail if any word in a PDF lies outside its page (minus a safety margin).

Usage: check_bbox.py PDF [--no-overlap] [--align A B] [--expect WORD ...]
  --no-overlap    also fail if two words on a page overprint each other.
  --align A B     also fail unless the first words A and B sit on the same
                  baseline (bottoms within 3 pt), e.g. a sidenote and its mark.
  --expect WORD   also fail unless WORD occurs somewhere in the PDF's text.
Uses `pdftotext -bbox` (poppler). Exit 0 when every word is inside.
"""
import subprocess
import sys
import xml.etree.ElementTree as ET

MARGIN_PT = 5 / 25.4 * 72  # 5 mm


def words(pdf: str):
    xhtml = subprocess.run(["pdftotext", "-bbox", pdf, "-"], check=True,
                           capture_output=True, text=True).stdout
    root = ET.fromstring(xhtml)
    for n, page in enumerate(root.iter("{http://www.w3.org/1999/xhtml}page"), 1):
        width, height = float(page.get("width")), float(page.get("height"))
        for w in page.iter("{http://www.w3.org/1999/xhtml}word"):
            box = tuple(float(w.get(k)) for k in ("xMin", "yMin", "xMax", "yMax"))
            # Fonts may map "-" to a non-breaking or Unicode hyphen in the text layer.
            text = (w.text or "").replace("\u2011", "-").replace("\u2010", "-")
            yield n, width, height, box, text


def main(argv: list[str]) -> int:
    if not argv:
        print(__doc__)
        return 2
    pdf, expect, align = argv[0], [], None
    if "--expect" in argv:
        expect = argv[argv.index("--expect") + 1:]
    if "--align" in argv:
        i = argv.index("--align")
        align = (argv[i + 1], argv[i + 2])
    no_overlap = "--no-overlap" in argv
    outside, seen, bottoms, boxes = [], set(), {}, {}
    for page, width, height, (x0, y0, x1, y1), text in words(pdf):
        seen.add(text)
        bottoms.setdefault(text, (page, y1))
        boxes.setdefault(page, []).append((x0, y0, x1, y1, text))
        if x0 < MARGIN_PT or y0 < MARGIN_PT or x1 > width - MARGIN_PT or y1 > height - MARGIN_PT:
            outside.append(f"page {page}: '{text}' at ({x0:.0f},{y0:.0f})-({x1:.0f},{y1:.0f})")
    missing = [w for w in expect if not any(w in s for s in seen)]
    for line in outside[:20]:
        print("OUTSIDE", line)
    for w in missing:
        print("MISSING", w)
    overlaps = []
    if no_overlap:
        for page, bs in boxes.items():
            bs.sort()
            for i, (ax0, ay0, ax1, ay1, at) in enumerate(bs):
                for bx0, by0, bx1, by1, bt in bs[i + 1:]:
                    if bx0 >= ax1:
                        break
                    w = min(ax1, bx1) - max(ax0, bx0)
                    h = min(ay1, by1) - max(ay0, by0)
                    small = min((ax1 - ax0) * (ay1 - ay0), (bx1 - bx0) * (by1 - by0))
                    if w > 0 and h > 0 and small > 0 and w * h > 0.3 * small:
                        overlaps.append(f"page {page}: '{at}' overprints '{bt}'")
        for line in overlaps[:20]:
            print("OVERLAP", line)
    misaligned = 0
    if align:
        a, b = (bottoms.get(w) for w in align)
        if not a or not b or a[0] != b[0] or abs(a[1] - b[1]) > 3:
            print(f"MISALIGNED {align[0]} {a} vs {align[1]} {b}")
            misaligned = 1
    print(f"check_bbox: {len(outside)} words outside, {len(missing)} expected words missing")
    return 1 if outside or missing or misaligned or overlaps else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

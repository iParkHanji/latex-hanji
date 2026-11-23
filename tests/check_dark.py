#!/usr/bin/env python3
"""Fail if a dark-mode PDF draws near-black ink on its espresso page.

Usage: check_dark.py PDF
Renders every page in greyscale (pdftoppm -gray, PGM) and counts pixels much
darker than the darkest Hanji surface (bg_deep, grey ~21 of 255). Text set in
light ink never produces those; text that fell back to black does.
Exit 0 when no page has more than 0.02% such pixels.
"""
import subprocess
import sys
import tempfile
from pathlib import Path

NEAR_BLACK = 12        # grey level; hanji dark surfaces are all >= ~20
MAX_FRACTION = 0.0002  # tolerate stray antialiasing


def pgm_pixels(path: Path) -> bytes:
    data = path.read_bytes()
    # P5 header: magic, width, height, maxval, each separated by whitespace.
    fields, pos = [], 0
    while len(fields) < 4:
        while data[pos:pos + 1].isspace():
            pos += 1
        if data[pos:pos + 1] == b"#":
            pos = data.index(b"\n", pos) + 1
            continue
        end = pos
        while not data[end:end + 1].isspace():
            end += 1
        fields.append(data[pos:end])
        pos = end
    return data[pos + 1:]


def main(argv: list[str]) -> int:
    if len(argv) != 1:
        print(__doc__)
        return 2
    bad_pages = []
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(["pdftoppm", "-gray", "-r", "60", argv[0], f"{tmp}/p"], check=True)
        for page in sorted(Path(tmp).glob("p-*.pgm")):
            px = pgm_pixels(page)
            dark = sum(1 for v in px if v < NEAR_BLACK)
            if dark / len(px) > MAX_FRACTION:
                bad_pages.append(f"{page.stem}: {dark} near-black pixels ({dark / len(px):.3%})")
    for line in bad_pages:
        print("DARK INK", line)
    print(f"check_dark: {len(bad_pages)} pages with near-black ink")
    return 1 if bad_pages else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

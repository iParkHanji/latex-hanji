#!/usr/bin/env python3
"""Check that page 1 of a PDF is dark or light overall.

Usage: page_tone.py PDF dark|light
Renders page 1 in greyscale and compares its mean grey with the midpoint.
"""
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from check_dark import pgm_pixels  # noqa: E402


def main(argv: list[str]) -> int:
    if len(argv) != 2 or argv[1] not in ("dark", "light"):
        print(__doc__)
        return 2
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(["pdftoppm", "-gray", "-r", "20", "-f", "1", "-l", "1",
                        "-singlefile", argv[0], f"{tmp}/p"], check=True)
        px = pgm_pixels(Path(tmp, "p.pgm"))
    mean = sum(px) / len(px)
    tone = "dark" if mean < 128 else "light"
    print(f"page_tone: mean grey {mean:.0f} → {tone}")
    return 0 if tone == argv[1] else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

#!/usr/bin/env python3
"""WCAG AA contrast check for the colour roles in tex/hanji-colors.sty.

Every declared (text, background) pair must reach 4.5:1 in every mode.
Exit status 0 when all pairs pass, 1 otherwise.
"""
import re
import sys
from pathlib import Path

STY = Path(__file__).resolve().parents[1] / "tex" / "hanji-colors.sty"
MODES = ("light", "dark", "print")
MINIMUM = 4.5

HUES = ("Blue", "Orange", "Green", "Red", "Cyan", "Magenta")
PAIRS = (
    [(f"hanji{t}", "hanjiPage") for t in
     ("Ink", "InkDim", "InkSubtle", "Comment", "Accent") + HUES]
    + [(f"hanji{t}", "hanjiPaper") for t in ("Ink", "InkDim", "Accent")]
    + [(f"hanji{t}", "hanjiSurface") for t in
       ("Ink", "InkDim", "InkSubtle", "CommentOnSurface")
       + tuple(f"{h}OnSurface" for h in HUES)]
    + [(f"hanji{t}", "hanjiCard") for t in ("Ink", "InkDim")]
    # Highlighted code (pandoc tokens) sits on hanjiPaper.
    + [(f"hanji{t}", "hanjiPaper") for t in ("Comment",) + HUES]
    # Beamer example text and links inside surface boxes use *OnSurface roles
    # that must also pass on the page.
    + [(f"hanji{t}OnSurface", "hanjiPage") for t in ("Green", "Blue")]
)


def parse(text: str) -> dict[str, dict[str, str]]:
    """Map mode -> {role: RRGGBB} from the generated package."""
    modes: dict[str, dict[str, str]] = {}
    current = None
    for line in text.splitlines():
        m = re.match(r"% mode: (\w+)", line)
        if m:
            current = modes.setdefault(m.group(1), {})
            continue
        m = re.search(r"\\definecolor\{(\w+)\}\{HTML\}\{([0-9A-Fa-f]{6})\}", line)
        if m and current is not None:
            current[m.group(1)] = m.group(2)
    return modes


def luminance(hex6: str) -> float:
    def channel(v: int) -> float:
        c = v / 255
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = (int(hex6[i:i + 2], 16) for i in (0, 2, 4))
    return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)


def ratio(a: str, b: str) -> float:
    hi, lo = sorted((luminance(a), luminance(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)


def main() -> int:
    if not STY.exists():
        print(f"FAIL: {STY} not found (run scripts/sync-colors)")
        return 1
    modes = parse(STY.read_text(encoding="utf-8"))
    failures = 0
    for mode in MODES:
        roles = modes.get(mode)
        if not roles:
            print(f"FAIL [{mode}]: no colour block")
            failures += 1
            continue
        for fg, bg in PAIRS:
            if fg not in roles or bg not in roles:
                print(f"FAIL [{mode}]: missing role {fg if fg not in roles else bg}")
                failures += 1
                continue
            r = ratio(roles[fg], roles[bg])
            if r < MINIMUM:
                print(f"FAIL [{mode}]: {fg} #{roles[fg]} on {bg} #{roles[bg]} = {r:.2f}")
                failures += 1
    checked = len(PAIRS) * len(MODES)
    print(f"contrast: {checked - failures}/{checked} pairs >= {MINIMUM}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())

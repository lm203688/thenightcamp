#!/usr/bin/env python3
"""Export 12 gallery captures (360x640 JPEG) into web/shots for GitHub Pages."""
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "web", "shots")

SELECTION = [
    "01_title.png",
    "02_camp_01_fresh.png",
    "03_camp_05_mid.png",
    "04_camp_05_solved.png",
    "05_camp_16_clearing2.png",
    "06_camp_46_clearing4.png",
    "07_camp_90_final.png",
    "08_ledger_clearing3.png",
    "12_manual.png",
    "09_notes_p1.png",
    "11_note_ridge.png",
    "13_daily.png",
]


def main():
    os.makedirs(OUT, exist_ok=True)
    for i, name in enumerate(SELECTION, 1):
        src = os.path.join(ROOT, "shots", name)
        dst = os.path.join(OUT, "shot-%02d.jpg" % i)
        im = Image.open(src).convert("RGB")
        if im.size != (360, 640):
            im = im.resize((360, 640), Image.LANCZOS)
        im.save(dst, "JPEG", quality=88, optimize=True, progressive=True)
        print("wrote", dst, im.size, os.path.getsize(dst))


if __name__ == "__main__":
    main()
#!/usr/bin/env python3
"""Build docs/contact_sheet.png from the 14 captures at 360x640."""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT_DIR = os.path.join(ROOT, "assets", "fonts")
F_BOLD = os.path.join(FONT_DIR, "Lato-Bold.ttf")
F_REG = os.path.join(FONT_DIR, "Lato-Regular.ttf")

BG = (7, 20, 24)
TEXT = (240, 236, 214)
GOLD = (243, 197, 110)
MUTED = (150, 176, 168)

SHOTS = [
    ("01_title.png", "01 / TITLE"),
    ("02_camp_01_fresh.png", "02 / CAMP 01 FRESH"),
    ("03_camp_05_mid.png", "03 / CAMP 05 MIDWAY"),
    ("04_camp_05_solved.png", "04 / CLEAR PITCH"),
    ("05_camp_16_clearing2.png", "05 / CLEARING II: CAMP 16"),
    ("06_camp_46_clearing4.png", "06 / CLEARING IV: CAMP 46"),
    ("07_camp_90_final.png", "07 / FINAL CAMP 90"),
    ("08_ledger_clearing3.png", "08 / THE CAMP LEDGER"),
    ("09_notes_p1.png", "09 / CAMP NOTES I"),
    ("10_notes_p2.png", "10 / CAMP NOTES II"),
    ("11_note_ridge.png", "11 / CAMP NOTE FILE"),
    ("12_manual.png", "12 / HOW TO PLAY"),
    ("13_daily.png", "13 / DAILY CAMP 30 DEC"),
    ("14_settings.png", "14 / SETTINGS"),
]

COLS = 4
CELL_W, CELL_H = 360, 640
PAD = 26
CAP_H = 54


def main():
    rows = (len(SHOTS) + COLS - 1) // COLS
    head_h = 118
    W = PAD + COLS * (CELL_W + PAD)
    H = head_h + rows * (CELL_H + CAP_H + PAD) + PAD
    sheet = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(sheet)
    fb = ImageFont.truetype(F_BOLD, 34)
    fr = ImageFont.truetype(F_REG, 20)
    title = "COMPILE ERRORS: THE NIGHT CAMP  /  CAPTURE SHEET"
    tw = d.textlength(title, font=fb)
    d.text(((W - tw) / 2, 32), title, font=fb, fill=TEXT)
    sub = "14 captures at 360x640  /  Godot 4.8  /  90 camps + 366 daily camps  /  English only"
    sw = d.textlength(sub, font=fr)
    d.text(((W - sw) / 2, 78), sub, font=fr, fill=GOLD)
    for i, (name, cap) in enumerate(SHOTS):
        r, c = divmod(i, COLS)
        x = PAD + c * (CELL_W + PAD)
        y = head_h + r * (CELL_H + CAP_H + PAD)
        im = Image.open(os.path.join(ROOT, "shots", name)).convert("RGB")
        sheet.paste(im, (x, y))
        d.rectangle([x - 1, y - 1, x + CELL_W, y + CELL_H], outline=(64, 104, 96))
        cw = d.textlength(cap, font=fr)
        d.text((x + (CELL_W - cw) / 2, y + CELL_H + 14), cap, font=fr, fill=MUTED)
    out = os.path.join(ROOT, "docs", "contact_sheet.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    sheet.save(out)
    print("wrote", out, sheet.size)


if __name__ == "__main__":
    main()
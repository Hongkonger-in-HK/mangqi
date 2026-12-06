#!/usr/bin/env python3
"""Cut Grok-flat-2b sheet into assets/pieces/lishu/ 512×512 circular RGBA (2026-11-09)."""
from __future__ import annotations

import math
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path("/workspace/mangqi-godot")
SHEET = Path("/workspace/mangqi-char-redesign/pieces/grok/Grok-flat-2b.jpg")
MIRROR = ROOT / "Docs/art_drafts/piece_style_locked_20261109b/Grok-flat-2b.jpg"
OUT = ROOT / "assets/pieces/lishu"
PREV = ROOT / "Docs/art_drafts/piece_style_locked_20261109b"
OUT_SIZE = 512
# Unified outer radius so face/hidden share diameter (disc-align standard).
UNIFIED_R = 58.0


def circular_mask(size: int) -> Image.Image:
    m = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(m)
    d.ellipse([1, 1, size - 2, size - 2], fill=255)
    return m


def crop_circle_rgba(bgr: np.ndarray, cx: float, cy: float, r: float, out_size: int) -> Image.Image:
    h, w = bgr.shape[:2]
    r_i = int(math.ceil(r)) + 3
    x0 = max(0, int(round(cx)) - r_i)
    y0 = max(0, int(round(cy)) - r_i)
    x1 = min(w, int(round(cx)) + r_i)
    y1 = min(h, int(round(cy)) + r_i)
    patch = bgr[y0:y1, x0:x1]
    ph, pw = patch.shape[:2]
    side = max(ph, pw, 2 * r_i)
    canvas = np.zeros((side, side, 3), dtype=np.uint8)
    # neutral fill (masked out)
    canvas[:] = (200, 220, 180)
    ox = (side - pw) // 2
    oy = (side - ph) // 2
    canvas[oy : oy + ph, ox : ox + pw] = patch
    lcx = cx - x0 + ox
    lcy = cy - y0 + oy
    r_use = r + 1.0
    x_a = max(0, int(round(lcx - r_use)))
    y_a = max(0, int(round(lcy - r_use)))
    x_b = min(side, int(round(lcx + r_use)))
    y_b = min(side, int(round(lcy + r_use)))
    sq = canvas[y_a:y_b, x_a:x_b]
    rgb = cv2.cvtColor(sq, cv2.COLOR_BGR2RGB)
    im = Image.fromarray(rgb).convert("RGBA")
    im = im.resize((out_size, out_size), Image.LANCZOS)
    out = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
    out.paste(im, (0, 0))
    out.putalpha(circular_mask(out_size))
    return out


def detect_rows(bgr: np.ndarray):
    gray = cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY)
    blur = cv2.GaussianBlur(gray, (7, 7), 1.5)
    circles = cv2.HoughCircles(
        blur,
        cv2.HOUGH_GRADIENT,
        dp=1.2,
        minDist=100,
        param1=50,
        param2=28,
        minRadius=45,
        maxRadius=85,
    )
    if circles is None:
        raise RuntimeError("Hough found no circles on Grok-flat-2b")
    H, W = gray.shape
    pts = [(int(x), int(y), int(r)) for x, y, r in np.round(circles[0]).astype(int)
           if 40 < x < W - 40 and 40 < y < H - 40]
    rows: list[list[tuple[int, int, int]]] = []
    for x, y, r in sorted(pts, key=lambda t: t[1]):
        placed = False
        for row in rows:
            if abs(row[0][1] - y) <= 45:
                row.append((x, y, r))
                placed = True
                break
        if not placed:
            rows.append([(x, y, r)])
    for row in rows:
        row.sort(key=lambda t: t[0])
    rows.sort(key=lambda row: sum(p[1] for p in row) / len(row))
    if len(rows) < 5 or any(len(r) < 8 for r in rows[:5]):
        # Geometric fallback 5×8
        print("WARN hough rows incomplete", [(len(r),) for r in rows], "→ geometric grid")
        xs = [113, 267, 416, 566, 715, 861, 1009, 1159]
        ys = [83, 220, 356, 490, 628]
        rows = [[(x, y, int(UNIFIED_R)) for x in xs] for y in ys]
    else:
        rows = [r[:8] for r in rows[:5]]
    return rows


def main():
    PREV.mkdir(parents=True, exist_ok=True)
    bgr = cv2.imread(str(SHEET))
    if bgr is None:
        bgr = cv2.imread(str(MIRROR))
    if bgr is None:
        raise SystemExit("cannot read Grok-flat-2b.jpg")
    rows = detect_rows(bgr)
    print("rows:", [(len(r), int(sum(p[1] for p in r) / len(r)),
                     int(sum(p[2] for p in r) / len(r))) for r in rows])
    red1, red2, blk1, blk2, back = rows
    # Row1: 帥仕相馬炮車兵兵
    mapping = {
        "red-shi.png": red1[0],
        "red-shi-advisor.png": red1[1],
        "red-xiang.png": red1[2],
        "red-ma.png": red1[3],
        "red-pao.png": red1[4],
        "red-ju.png": red1[5],
        "red-bing.png": red1[6],
        "red-zu.png": red1[6],
        "red-bing_glyph.png": red1[6],
        "black-jiang.png": blk1[0],
        "black-shi.png": blk1[1],
        "black-xiang.png": blk1[2],
        "black-ma.png": blk1[3],
        "black-pao.png": blk1[4],
        "black-ju.png": blk1[5],
        "black-zu.png": blk1[6],
        "hidden.png": back[0],
    }
    preview = Image.fromarray(cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB))
    draw = ImageDraw.Draw(preview)
    for name, (x, y, _r) in mapping.items():
        out = crop_circle_rgba(bgr, float(x), float(y), UNIFIED_R, OUT_SIZE)
        out.save(OUT / name)
        print(f"  wrote lishu/{name} from ({x},{y}) r={UNIFIED_R}")
        draw.ellipse([x - UNIFIED_R, y - UNIFIED_R, x + UNIFIED_R, y + UNIFIED_R],
                     outline=(0, 180, 0), width=2)
        draw.text((x - 24, y - UNIFIED_R - 14), name.replace(".png", ""), fill=(0, 100, 0))
    preview.resize((1280, 720), Image.LANCZOS).save(PREV / "_cut_debug_grok_flat2b.png")
    names = [
        "red-shi.png", "red-shi-advisor.png", "red-xiang.png", "red-ma.png",
        "red-pao.png", "red-ju.png", "red-bing.png",
        "black-jiang.png", "black-shi.png", "black-xiang.png", "black-ma.png",
        "black-pao.png", "black-ju.png", "black-zu.png", "hidden.png",
    ]
    sheet = Image.new("RGBA", (512 * 5, 512 * 3), (40, 40, 40, 255))
    for i, n in enumerate(names):
        im = Image.open(OUT / n)
        sheet.paste(im, ((i % 5) * 512, (i // 5) * 512), im)
    sheet.resize((1280, 768), Image.LANCZOS).save(PREV / "_cut_preview_grok_flat2b_lishu.png")
    print("GROK_FLAT2B_CUT_OK")


if __name__ == "__main__":
    main()

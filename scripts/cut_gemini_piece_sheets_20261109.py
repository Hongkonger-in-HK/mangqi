#!/usr/bin/env python3
"""Cut Gemini-flat-2 / Gemini-3d-1 sheets into lishu + stack face assets (2026-11-09)."""
from __future__ import annotations

import math
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path("/workspace/mangqi-godot")
FLAT = ROOT / "Docs/art_drafts/piece_style_locked_20261109/Gemini-flat-2.png"
SHEET3D = ROOT / "Docs/art_drafts/piece_style_locked_20261109/Gemini-3d-1.png"
OUT_LISHU = ROOT / "assets/pieces/lishu"
OUT_STACK = ROOT / "assets/stack/piece"
PREV = ROOT / "Docs/art_drafts/piece_style_locked_20261109"


def circular_mask(size: int) -> Image.Image:
    m = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(m)
    # 1px inset to avoid fringe
    d.ellipse([1, 1, size - 2, size - 2], fill=255)
    return m


def crop_circle_rgba(bgr: np.ndarray, cx: float, cy: float, r: float, out_size: int) -> Image.Image:
    """Crop square around circle, resize, apply circular alpha."""
    h, w = bgr.shape[:2]
    r_i = int(math.ceil(r)) + 2
    x0 = max(0, int(round(cx)) - r_i)
    y0 = max(0, int(round(cy)) - r_i)
    x1 = min(w, int(round(cx)) + r_i)
    y1 = min(h, int(round(cy)) + r_i)
    patch = bgr[y0:y1, x0:x1]
    # pad if near edge
    ph, pw = patch.shape[:2]
    side = max(ph, pw, 2 * r_i)
    canvas = np.zeros((side, side, 3), dtype=np.uint8)
    # fill with edge color approx cream -> will be masked
    canvas[:] = (220, 245, 255)  # BGR cream
    ox = (side - pw) // 2
    oy = (side - ph) // 2
    canvas[oy : oy + ph, ox : ox + pw] = patch
    # local center
    lcx = cx - x0 + ox
    lcy = cy - y0 + oy
    # extract exact circle bounding box
    r_use = r + 1.5
    x_a = int(round(lcx - r_use))
    y_a = int(round(lcy - r_use))
    x_b = int(round(lcx + r_use))
    y_b = int(round(lcy + r_use))
    # clamp
    x_a = max(0, x_a)
    y_a = max(0, y_a)
    x_b = min(side, x_b)
    y_b = min(side, y_b)
    sq = canvas[y_a:y_b, x_a:x_b]
    rgb = cv2.cvtColor(sq, cv2.COLOR_BGR2RGB)
    im = Image.fromarray(rgb).convert("RGBA")
    im = im.resize((out_size, out_size), Image.LANCZOS)
    mask = circular_mask(out_size)
    out = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
    out.paste(im, (0, 0))
    out.putalpha(mask)
    return out


def detect_flat_circles(bgr: np.ndarray):
    gray = cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY)
    blur = cv2.GaussianBlur(gray, (9, 9), 2)
    circles = cv2.HoughCircles(
        blur,
        cv2.HOUGH_GRADIENT,
        dp=1.2,
        minDist=250,
        param1=50,
        param2=30,
        minRadius=120,
        maxRadius=170,
    )
    if circles is None:
        raise RuntimeError("no flat circles")
    pts = np.round(circles[0]).astype(int).tolist()
    # NMS-ish by sorting
    pts.sort(key=lambda t: (t[1] // 80, t[0]))
    return pts


def cluster_rows(pts, y_tol=80):
    rows = []
    for x, y, r in pts:
        placed = False
        for row in rows:
            if abs(row[0][1] - y) <= y_tol:
                row.append((x, y, r))
                placed = True
                break
        if not placed:
            rows.append([(x, y, r)])
    for row in rows:
        row.sort(key=lambda t: t[0])
    rows.sort(key=lambda row: sum(p[1] for p in row) / len(row))
    return rows


def cut_flat():
    bgr = cv2.imread(str(FLAT))
    pts = detect_flat_circles(bgr)
    rows = cluster_rows(pts, y_tol=100)
    print("FLAT rows:", [(len(r), int(sum(p[1] for p in r) / len(r))) for r in rows])
    # Expect 4 rows of 8 + BACK
    face_rows = [r for r in rows if len(r) >= 7]
    back_cands = [r for r in rows if len(r) <= 2]
    if len(face_rows) < 4:
        raise RuntimeError(f"expected 4 face rows, got {len(face_rows)}")
    red1, red2, blk1, blk2 = face_rows[:4]
    # pad/trim to 8
    def take8(row):
        return row[:8] if len(row) >= 8 else row

    red1, red2, blk1, blk2 = map(take8, (red1, red2, blk1, blk2))
    # labels row1: 帥仕相馬炮車兵兵
    mapping = {
        "red-shi.png": red1[0],
        "red-shi-advisor.png": red1[1],
        "red-xiang.png": red1[2],
        "red-ma.png": red1[3],
        "red-pao.png": red1[4],
        "red-ju.png": red1[5],
        "red-bing.png": red1[6],
        "black-jiang.png": blk1[0],
        "black-shi.png": blk1[1],
        "black-xiang.png": blk1[2],
        "black-ma.png": blk1[3],
        "black-pao.png": blk1[4],
        "black-ju.png": blk1[5],
        "black-zu.png": blk1[6],
    }
    # BACK: largest / lowest single
    back = None
    if back_cands:
        flat_back = [p for r in back_cands for p in r]
        flat_back.sort(key=lambda t: t[1])
        back = flat_back[-1]
    else:
        # fallback: lowest circle
        back = max(pts, key=lambda t: t[1])
    mapping["hidden.png"] = back
    # also align redundant fallbacks
    mapping["red-zu.png"] = red1[6]  # bing as red soldier fallback
    mapping["red-bing_glyph.png"] = red1[6]

    mean_r = float(np.mean([mapping[k][2] for k in mapping if k.endswith(".png") and k != "hidden.png"]))
    print(f"FLAT mean_r={mean_r:.1f} back={back}")

    preview = Image.fromarray(cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB))
    draw = ImageDraw.Draw(preview)
    for name, (x, y, r) in mapping.items():
        out = crop_circle_rgba(bgr, x, y, r * 0.98, 512)
        out.save(OUT_LISHU / name)
        print(f"  wrote lishu/{name} from ({x},{y}) r={r}")
        draw.ellipse([x - r, y - r, x + r, y + r], outline=(0, 255, 0), width=3)
        draw.text((x - 20, y - r - 18), name.replace(".png", ""), fill=(0, 128, 0))
    preview.resize((1376, 768), Image.LANCZOS).save(PREV / "_cut_debug_flat.png")
    # contact sheet of outputs
    names = [
        "red-shi.png",
        "red-shi-advisor.png",
        "red-xiang.png",
        "red-ma.png",
        "red-pao.png",
        "red-ju.png",
        "red-bing.png",
        "black-jiang.png",
        "black-shi.png",
        "black-xiang.png",
        "black-ma.png",
        "black-pao.png",
        "black-ju.png",
        "black-zu.png",
        "hidden.png",
    ]
    sheet = Image.new("RGBA", (512 * 5, 512 * 3), (40, 40, 40, 255))
    for i, n in enumerate(names):
        im = Image.open(OUT_LISHU / n)
        sheet.paste(im, ((i % 5) * 512, (i // 5) * 512), im)
    sheet.resize((1280, 768), Image.LANCZOS).save(PREV / "_cut_preview_lishu.png")
    print("FLAT done")


def cut_3d():
    bgr = cv2.imread(str(SHEET3D))
    gray = cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY)
    blur = cv2.GaussianBlur(gray, (7, 7), 1.5)
    circles = cv2.HoughCircles(
        blur,
        cv2.HOUGH_GRADIENT,
        dp=1.2,
        minDist=300,
        param1=80,
        param2=40,
        minRadius=100,
        maxRadius=160,
    )
    if circles is None:
        raise RuntimeError("no 3d circles")
    pts = np.round(circles[0]).astype(int).tolist()
    # filter edge junk
    h, w = gray.shape
    pts = [p for p in pts if 80 < p[0] < w - 80 and 200 < p[1] < h - 40]
    rows = cluster_rows(pts, y_tol=120)
    print("3D rows:", [(len(r), int(sum(p[1] for p in r) / len(r))) for r in rows])
    # Prefer rows with 7 pieces (red/black), then back
    face_rows = [r for r in rows if len(r) >= 6]
    if len(face_rows) < 2:
        raise RuntimeError(f"need red+black rows, got {len(face_rows)}")
    red = face_rows[0][:7]
    blk = face_rows[1][:7]
    # BACK flat top: look for dark circle in lower third, leftish
    lower = [p for p in pts if p[1] > 1100]
    # also search specifically for dark back disc
    back = None
    if lower:
        # prefer leftmost in lower band with moderate r
        lower.sort(key=lambda t: t[0])
        back = lower[0]
    # refine back with color: dark wood
    hsv = cv2.cvtColor(bgr, cv2.COLOR_BGR2HSV)
    best_back = None
    best_score = -1
    for x, y, r in pts:
        if y < 1050:
            continue
        # sample center darkness
        patch = gray[max(0, y - 20) : y + 20, max(0, x - 20) : x + 20]
        if patch.size == 0:
            continue
        darkness = 255 - float(patch.mean())
        # left half preferred for top-down back
        score = darkness + (50 if x < w * 0.45 else 0)
        if score > best_score:
            best_score = score
            best_back = (x, y, r)
    if best_back:
        back = best_back
    print("3D red", red)
    print("3D blk", blk)
    print("3D back", back)

    # For 3D isometric tops: use slightly smaller radius to clip to white face
    mapping = {
        "face_red_shi.png": red[0],
        "face_red_shi_advisor.png": red[1],
        "face_red_xiang.png": red[2],
        "face_red_ma.png": red[3],
        "face_red_pao.png": red[4],
        "face_red_ju.png": red[5],
        "face_red_bing.png": red[6],
        "face_black_jiang.png": blk[0],
        "face_black_shi.png": blk[1],
        "face_black_xiang.png": blk[2],
        "face_black_ma.png": blk[3],
        "face_black_pao.png": blk[4],
        "face_black_ju.png": blk[5],
        "face_black_zu.png": blk[6],
        "piece_hidden_back.png": back,
    }
    # fallback aliases
    mapping["face_red_zu.png"] = red[6]
    mapping["face_red_bing_glyph.png"] = red[6]

    preview = Image.fromarray(cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB))
    draw = ImageDraw.Draw(preview)
    for name, (x, y, r) in mapping.items():
        # top face is a bit smaller than full cylinder silhouette
        r_face = r * 0.92
        out = crop_circle_rgba(bgr, x, y, r_face, 1024)
        out.save(OUT_STACK / name)
        print(f"  wrote stack/{name} from ({x},{y}) r={r}")
        draw.ellipse([x - r, y - r, x + r, y + r], outline=(0, 200, 255), width=3)
        draw.text((x - 30, y - r - 18), name.replace(".png", "").replace("face_", ""), fill=(0, 100, 180))
    preview.resize((1376, 768), Image.LANCZOS).save(PREV / "_cut_debug_3d.png")

    names = [
        "face_red_shi.png",
        "face_red_shi_advisor.png",
        "face_red_xiang.png",
        "face_red_ma.png",
        "face_red_pao.png",
        "face_red_ju.png",
        "face_red_bing.png",
        "face_black_jiang.png",
        "face_black_shi.png",
        "face_black_xiang.png",
        "face_black_ma.png",
        "face_black_pao.png",
        "face_black_ju.png",
        "face_black_zu.png",
        "piece_hidden_back.png",
    ]
    sheet = Image.new("RGBA", (512 * 5, 512 * 3), (30, 30, 30, 255))
    for i, n in enumerate(names):
        im = Image.open(OUT_STACK / n).resize((512, 512), Image.LANCZOS)
        sheet.paste(im, ((i % 5) * 512, (i // 5) * 512), im)
    sheet.resize((1280, 768), Image.LANCZOS).save(PREV / "_cut_preview_stack.png")
    print("3D done (side albedo NOT replaced)")


def main():
    cut_flat()
    cut_3d()


if __name__ == "__main__":
    main()

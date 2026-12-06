#!/usr/bin/env python3
"""Cut Grok-classic-topdown-full into assets/pieces/lishu/ 512×512 circular RGBA (2026-11-10).

Source (unique): /workspace/mangqi-char-redesign/pieces/topdown/Grok-classic-topdown-full.png
Do NOT use _rejected_gemini_look* sheets.
Layout (confirmed visually):
  RED  row: 帥 仕 相 車 馬 炮 兵
  BLACK row: 將 士 象 車 馬 炮 卒
  BACK:      hidden (blank dark wood)
"""
from __future__ import annotations

import hashlib
import math
import shutil
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path("/workspace/mangqi-godot")
SHEET = Path("/workspace/mangqi-char-redesign/pieces/topdown/Grok-classic-topdown-full.png")
# Forbidden — kept only so we can assert we did not read it.
REJECTED_DIR = Path("/workspace/mangqi-char-redesign/pieces/topdown/_rejected_gemini_look_20261110")
OUT = ROOT / "assets/pieces/lishu"
BACKUP_DIR = ROOT / "assets/pieces/lishu/_pre_classic_topdown_cut_20261110"
PREV = ROOT / "Docs/art_drafts/piece_topdown_20261110"
OUT_SIZE = 512
# Cream sheet background (face interiors are also cream — detect the wood RING, not "not-cream").
CREAM = np.array([253.0, 240.0, 221.0], dtype=np.float32)
DIST_WOOD = 40.0
# Layout labels must stay on the locked filenames.
ROW_RED = [
    "red-shi.png",
    "red-shi-advisor.png",
    "red-xiang.png",
    "red-ju.png",
    "red-ma.png",
    "red-pao.png",
    "red-bing.png",
]
ROW_BLACK = [
    "black-jiang.png",
    "black-shi.png",
    "black-xiang.png",
    "black-ju.png",
    "black-ma.png",
    "black-pao.png",
    "black-zu.png",
]
# Fallback / historical aliases — keep aligned with 兵; red-bing_glyph is unused by game code.
ALIASES = {
    "red-zu.png": "red-bing.png",
    "red-bing_glyph.png": "red-bing.png",
}


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def cream_dist(rgb: np.ndarray) -> np.ndarray:
    return np.linalg.norm(rgb.astype(np.float32) - CREAM, axis=2)


def detect_discs(rgb: np.ndarray) -> list[tuple[float, float, float]]:
    """Return 15 (cx, cy, r) — 7 red + 7 black + hidden — via outer wood-ring contours."""
    dist = cream_dist(rgb)
    # Wood rim + ink (not cream bg, not cream face).
    mask = (dist > 28).astype(np.uint8) * 255
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, kernel)
    mask = cv2.morphologyEx(mask, cv2.MORPH_OPEN, kernel)
    cnts, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    cands: list[tuple[float, float, float, float]] = []
    for c in cnts:
        area = cv2.contourArea(c)
        if area < 8000:
            continue
        (x, y), r = cv2.minEnclosingCircle(c)
        circ = float(area / (math.pi * r * r)) if r > 0 else 0.0
        cands.append((float(x), float(y), float(r), circ))
    # Keep the large near-circular discs. 兵 may have slightly lower circularity
    # because of nearby sheet decorations — still area-matched.
    discs = [t for t in cands if t[2] >= 55 and (t[3] >= 0.85 or t[2] < 80)]
    discs.sort(key=lambda t: (t[1], t[0]))
    # Cluster into rows by y.
    rows: list[list[tuple[float, float, float, float]]] = []
    for item in discs:
        placed = False
        for row in rows:
            if abs(row[0][1] - item[1]) <= 40:
                row.append(item)
                placed = True
                break
        if not placed:
            rows.append([item])
    for row in rows:
        row.sort(key=lambda t: t[0])
    rows.sort(key=lambda row: sum(p[1] for p in row) / len(row))
    print(
        "detect rows:",
        [(len(r), round(sum(p[1] for p in r) / len(r), 1),
          [round(p[3], 3) for p in r]) for r in rows],
    )
    face_rows = [r for r in rows if len(r) >= 7]
    back_rows = [r for r in rows if len(r) == 1]
    if len(face_rows) < 2:
        raise RuntimeError(f"expected 2 face rows of 7, got {[(len(r),) for r in rows]}")
    red = face_rows[0][:7]
    blk = face_rows[1][:7]
    if not back_rows:
        raise RuntimeError("hidden back disc not found")
    # Lowest single disc is the back.
    hidden = max((p for r in back_rows for p in r), key=lambda t: t[1])
    if len(red) != 7 or len(blk) != 7:
        raise RuntimeError(f"face row lengths red={len(red)} black={len(blk)}")
    result = [(x, y, r) for x, y, r, _c in red + blk + [hidden]]
    return result


def robust_center_and_radius(dist: np.ndarray, cx: float, cy: float) -> tuple[float, float, float]:
    """Outermost wood-rim hits in a tight radius band (50–75px) so sheet decorations cannot pull the center."""
    h, w = dist.shape
    angs = np.linspace(0, 2 * math.pi, 360, endpoint=False)

    def outer_points(cx_, cy_, rmin=50, rmax=75, thresh=DIST_WOOD):
        pts = []
        for ang in angs:
            for t in range(int(rmax), int(rmin) - 1, -1):
                x = int(round(cx_ + t * math.cos(ang)))
                y = int(round(cy_ + t * math.sin(ang)))
                if 0 <= x < w and 0 <= y < h and dist[y, x] > thresh:
                    pts.append((float(x), float(y), float(t)))
                    break
        return pts

    pts = outer_points(cx, cy)
    if len(pts) < 180:
        raise RuntimeError(f"too few outer-rim hits at seed ({cx:.1f},{cy:.1f}) n={len(pts)}")
    cx2 = float(sum(p[0] for p in pts) / len(pts))
    cy2 = float(sum(p[1] for p in pts) / len(pts))
    pts2 = outer_points(cx2, cy2)
    if len(pts2) < 180:
        r0 = float(np.median([p[2] for p in pts]))
        return cx2, cy2, r0
    cx3 = float(sum(p[0] for p in pts2) / len(pts2))
    cy3 = float(sum(p[1] for p in pts2) / len(pts2))
    r1 = float(np.median([p[2] for p in pts2]))
    return cx3, cy3, r1


def circular_mask(size: int) -> Image.Image:
    """Supersampled disc mask (smooth rim, 1px optical inset after downsample)."""
    over = 4
    big = size * over
    m = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(m)
    # 1px inset at output resolution → 4px at 4×
    inset = over
    d.ellipse([inset, inset, big - 1 - inset, big - 1 - inset], fill=255)
    return m.resize((size, size), Image.Resampling.LANCZOS)


def crop_circle_rgba(rgb: np.ndarray, cx: float, cy: float, r: float, out_size: int) -> Image.Image:
    h, w = rgb.shape[:2]
    # Crop a square centered on the disc, side = 2r (exact fill of the output circle).
    r_use = r
    x0 = int(math.floor(cx - r_use))
    y0 = int(math.floor(cy - r_use))
    x1 = int(math.ceil(cx + r_use))
    y1 = int(math.ceil(cy + r_use))
    side = max(x1 - x0, y1 - y0, 2)
    # Recenter the integer box on (cx, cy)
    x0 = int(round(cx - side / 2.0))
    y0 = int(round(cy - side / 2.0))
    x1 = x0 + side
    y1 = y0 + side
    canvas = np.zeros((side, side, 3), dtype=np.uint8)
    # Neutral fill is masked out; using cream would risk a fringe if the mask is short.
    canvas[:] = (0, 0, 0)
    sx0 = max(0, x0)
    sy0 = max(0, y0)
    sx1 = min(w, x1)
    sy1 = min(h, y1)
    dx0 = sx0 - x0
    dy0 = sy0 - y0
    canvas[dy0 : dy0 + (sy1 - sy0), dx0 : dx0 + (sx1 - sx0)] = rgb[sy0:sy1, sx0:sx1]
    im = Image.fromarray(canvas, "RGB").convert("RGBA")
    im = im.resize((out_size, out_size), Image.Resampling.LANCZOS)
    out = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
    out.paste(im, (0, 0))
    out.putalpha(circular_mask(out_size))
    # Clear RGB under full transparency.
    arr = np.array(out)
    arr[arr[:, :, 3] == 0, :3] = 0
    return Image.fromarray(arr, "RGBA")


def backup_lishu() -> Path:
    BACKUP_DIR.mkdir(parents=True, exist_ok=True)
    names = list(ROW_RED) + list(ROW_BLACK) + ["hidden.png"] + list(ALIASES.keys())
    copied = 0
    for name in names:
        src = OUT / name
        dest = BACKUP_DIR / name
        if not src.is_file():
            print(f"BACKUP skip missing live {name}")
            continue
        if dest.exists():
            print(f"BACKUP already present (kept): {dest}")
            continue
        shutil.copy2(src, dest)
        copied += 1
    print(f"BACKUP dir={BACKUP_DIR} newly_copied={copied}")
    return BACKUP_DIR


def main() -> None:
    if not SHEET.is_file():
        raise FileNotFoundError(SHEET)
    if "_rejected_gemini_look" in str(SHEET):
        raise RuntimeError("refusing rejected sheet path")
    print(f"SHEET {SHEET} sha256={sha256(SHEET)} bytes={SHEET.stat().st_size}")
    im = Image.open(SHEET)
    print(f"SHEET size={im.size} mode={im.mode}")
    # Sheet is RGBA but fully opaque cream — treat as RGB for detection.
    rgb = np.array(im.convert("RGB"))
    dist = cream_dist(rgb)
    raw = detect_discs(rgb)
    names = ROW_RED + ROW_BLACK + ["hidden.png"]
    # If a face's enclosing circle was inflated by nearby decorations (兵),
    # replace the seed with the row's interpolated grid position before refining.
    raw_list = list(raw)
    red_rs = [r for (_x, _y, r) in raw_list[:7]]
    blk_rs = [r for (_x, _y, r) in raw_list[7:14]]
    med_r = float(np.median(red_rs + blk_rs))
    for row_slice in (slice(0, 7), slice(7, 14)):
        xs = [raw_list[i][0] for i in range(row_slice.start, row_slice.stop)]
        ys = [raw_list[i][1] for i in range(row_slice.start, row_slice.stop)]
        rs = [raw_list[i][2] for i in range(row_slice.start, row_slice.stop)]
        good = [i for i, r in enumerate(rs) if r <= med_r + 2.5]
        if len(good) < 4:
            continue
        # median spacing / y from the well-circular discs
        gxs = [xs[i] for i in good]
        # expected x from median delta of consecutive good discs, applied along 0..6
        # Use least-squares line x = a + b*index on good columns.
        gi = np.array(good, dtype=np.float64)
        gx = np.array(gxs, dtype=np.float64)
        b, a = np.polyfit(gi, gx, 1)
        gy = float(np.median([ys[i] for i in good]))
        for i in range(7):
            if rs[i] > med_r + 2.5:
                idx = row_slice.start + i
                nx, ny = float(a + b * i), gy
                print(
                    f"  reseed index {idx} {names[idx]} "
                    f"({raw_list[idx][0]:.1f},{raw_list[idx][1]:.1f}) r={rs[i]:.1f} "
                    f"→ grid ({nx:.1f},{ny:.1f})"
                )
                raw_list[idx] = (nx, ny, med_r)
    raw = raw_list

    refined: list[tuple[str, float, float, float]] = []
    for name, (cx, cy, r_raw) in zip(names, raw):
        cx2, cy2, r2 = robust_center_and_radius(dist, cx, cy)
        refined.append((name, cx2, cy2, r2))
        print(
            f"  seed {name:22s} ({cx:.1f},{cy:.1f}) r_enclose={r_raw:.1f} "
            f"→ ({cx2:.2f},{cy2:.2f}) r_robust={r2:.2f}"
        )
    rs = [t[3] for t in refined]
    unified = float(np.median(rs))
    print(f"UNIFIED_R={unified:.3f}  per-piece robust r min={min(rs):.2f} max={max(rs):.2f}")
    # All faces + hidden must share the same output diameter (disc-align).
    PREV.mkdir(parents=True, exist_ok=True)
    backup_lishu()

    mapping = {name: (cx, cy) for name, cx, cy, _r in refined}
    preview = Image.fromarray(rgb)
    draw = ImageDraw.Draw(preview)
    wrote = []
    for name, (cx, cy) in mapping.items():
        out = crop_circle_rgba(rgb, cx, cy, unified, OUT_SIZE)
        dest = OUT / name
        out.save(dest)
        wrote.append(name)
        print(f"  wrote lishu/{name} from ({cx:.2f},{cy:.2f}) r={unified:.2f} sha={sha256(dest)[:16]}")
        draw.ellipse(
            [cx - unified, cy - unified, cx + unified, cy + unified],
            outline=(0, 160, 0),
            width=2,
        )
        draw.text((cx - 28, cy - unified - 14), name.replace(".png", ""), fill=(0, 100, 0))

    for alias, src_name in ALIASES.items():
        src_im = Image.open(OUT / src_name)
        dest = OUT / alias
        src_im.save(dest)
        wrote.append(alias)
        print(f"  aligned alias lishu/{alias} ← {src_name} sha={sha256(dest)[:16]}")

    preview.resize((1280, 720), Image.Resampling.LANCZOS).save(PREV / "_cut_debug_classic_topdown_20261110.png")
    # Dark contact sheet of live outputs
    roster_names = names  # 15 primary, no aliases
    cols, rows = 8, 2
    cell = 512
    sheet = Image.new("RGBA", (cell * cols, cell * rows), (32, 32, 40, 255))
    # 7+7 on two rows, hidden centered under
    # actually 8 cols: 7 faces + gap, hidden on a third row? Keep 2-row 7+7 and paste hidden at end.
    # Simpler: 8×2 with hidden in last cell of row 2 — that would be 15. Row1: 7 red + empty; row2: 7 black + hidden.
    for i, n in enumerate(ROW_RED):
        sheet.paste(Image.open(OUT / n), (i * cell, 0), Image.open(OUT / n))
    for i, n in enumerate(ROW_BLACK):
        imn = Image.open(OUT / n)
        sheet.paste(imn, (i * cell, cell), imn)
    him = Image.open(OUT / "hidden.png")
    sheet.paste(him, (7 * cell, cell), him)
    # also put a second hidden copy on row1 col7 for symmetry? skip
    sheet_sm = sheet.resize((1280, 320), Image.Resampling.LANCZOS)
    sheet_sm.save(PREV / "_cut_preview_classic_topdown_lishu_20261110.png")
    print("CUT_LIST", ",".join(wrote))
    print("CLASSIC_TOPDOWN_LISHU_CUT_OK")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Classic board: Gemini-board-flat-1 original pixels, cream exterior → RGBA transparent.

2026-11-10. Source is the flat-1 photograph/render only. No recolor, no procedural
wood, no bevel stripping, no reuse of the drifted live board-4x8.

Steps:
  1. Flood-fill cream / beige exterior from the canvas frame (color-distance
     threshold stays below the leak into the bright lip).
  2. Trim the residual drop-shadow apron under the board: in each column, find
     the bottom-most dark lip (lum ≤ 140) and clear keep-pixels strictly below
     it. Does not walk the top / side bevel.
  3. Keep every remaining pixel's original RGB (grain, gloss, thick lip, grid).
  4. High-quality LANCZOS scale to the live 1600×900 slot (RGB is spread under
     the matte first so the resampler does not pick up black from a=0).
  5. Backup live board-4x8, overwrite, write a dark-bg side-by-side compare.
"""
from __future__ import annotations

import hashlib
import shutil
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path("/workspace/mangqi-godot")
SRC = Path("/workspace/mangqi-char-redesign/boards/gemini/Gemini-board-flat-1.png")
SRC_DOCS = ROOT / "Docs/art_drafts/board_style_locked_20261109/Gemini-board-flat-1.png"
LIVE = ROOT / "assets/board/board-4x8.png"
BACKUP_DIR = ROOT / "assets/board/_pre_flat1_transparent_20261110"
COMPARE = ROOT / "Docs/screenshots/board_flat1_transparent_compare_20261110.png"

OUT_W, OUT_H = 1600, 900
CREAM_DIST_T = 90.0  # last safe 4-connected threshold before lip leak (~T=94)
LIP_LUM_MAX = 140.0
BOTTOM_SEARCH = 24
DARK_BG = (28, 28, 36)
FONT_PATH = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def cream_ref(rgb: np.ndarray) -> np.ndarray:
    h, w = rgb.shape[:2]
    corners = np.stack(
        [rgb[0, 0], rgb[0, w - 1], rgb[h - 1, 0], rgb[h - 1, w - 1]],
        axis=0,
    ).astype(np.float64)
    return corners.mean(axis=0)


def flood_cream_exterior(dist: np.ndarray, threshold: float) -> np.ndarray:
    """4-connected flood from the canvas frame through pixels close to cream."""
    h, w = dist.shape
    walk = dist <= threshold
    exterior = np.zeros((h, w), np.uint8)
    q: deque[tuple[int, int]] = deque()
    for x in range(w):
        for y in (0, h - 1):
            if walk[y, x] and not exterior[y, x]:
                exterior[y, x] = 1
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if walk[y, x] and not exterior[y, x]:
                exterior[y, x] = 1
                q.append((y, x))
    if not q:
        raise RuntimeError("cream flood found no frame seeds")
    while q:
        y, x = q.popleft()
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not exterior[ny, nx] and walk[ny, nx]:
                exterior[ny, nx] = 1
                q.append((ny, nx))
    return exterior


def trim_bottom_shadow(keep: np.ndarray, lum: np.ndarray) -> int:
    """Clear leftover drop-shadow below the dark lip; do not nibble the lip itself."""
    h, w = keep.shape
    cleared = 0
    for x in range(w):
        col = np.where(keep[:, x])[0]
        if col.size == 0:
            continue
        yb = int(col.max())
        y0 = max(0, yb - BOTTOM_SEARCH)
        y_dark = None
        for y in range(yb, y0 - 1, -1):
            if keep[y, x] and lum[y, x] <= LIP_LUM_MAX:
                y_dark = y
                break
        if y_dark is None:
            continue
        for y in range(y_dark + 1, yb + 1):
            if keep[y, x]:
                keep[y, x] = False
                cleared += 1
    return cleared


def spread_rgb_under_matte(rgb: np.ndarray, keep: np.ndarray) -> np.ndarray:
    """Copy nearest keep RGB into the exterior so LANCZOS does not sample black."""
    try:
        from scipy.ndimage import distance_transform_edt

        _dist, inds = distance_transform_edt(~keep, return_indices=True)
        filled = rgb[inds[0], inds[1]]
        filled = filled.copy()
        filled[keep] = rgb[keep]
        return filled
    except Exception:
        # Fallback: iterative 4-neighbor dilate of known colors.
        filled = rgb.astype(np.int16).copy()
        known = keep.copy()
        h, w = keep.shape
        for _ in range(max(h, w)):
            if known.all():
                break
            nxt = known.copy()
            for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                sy = slice(max(0, dy), h + min(0, dy))
                sx = slice(max(0, dx), w + min(0, dx))
                ty = slice(max(0, -dy), h + min(0, -dy))
                tx = slice(max(0, -dx), w + min(0, -dx))
                newly = (~known[sy, sx]) & known[ty, tx]
                filled[sy, sx][newly] = filled[ty, tx][newly]
                nxt[sy, sx] |= newly
            if nxt.sum() == known.sum():
                break
            known = nxt
        return np.clip(filled, 0, 255).astype(np.uint8)


def key_flat1(src_rgb: np.ndarray) -> np.ndarray:
    h, w = src_rgb.shape[:2]
    cream = cream_ref(src_rgb)
    dist = np.linalg.norm(src_rgb.astype(np.float64) - cream, axis=2)
    lum = (
        0.30 * src_rgb[:, :, 0].astype(np.float64)
        + 0.59 * src_rgb[:, :, 1].astype(np.float64)
        + 0.11 * src_rgb[:, :, 2].astype(np.float64)
    )
    exterior = flood_cream_exterior(dist, CREAM_DIST_T)
    keep = exterior == 0
    if not keep[h // 2, w // 2]:
        raise RuntimeError("flood leaked into board centre")
    # Guard: a high threshold would eat the bright lip / field (seen at T>=94).
    inner = keep[80 : h - 70, 120 : w - 120]
    if inner.mean() < 0.90:
        raise RuntimeError(f"too much inner loss after flood (keep={inner.mean():.3f})")
    cleared = trim_bottom_shadow(keep, lum)
    if keep.mean() < 0.40:
        raise RuntimeError(f"keep too small: {keep.mean():.3f}")
    cream_left = int((keep & (dist < 25)).sum())
    if cream_left:
        raise RuntimeError(f"cream-like pixels still marked keep: {cream_left}")

    rgb_filled = spread_rgb_under_matte(src_rgb, keep)
    rgba = np.zeros((h, w, 4), np.uint8)
    rgba[:, :, :3] = rgb_filled
    rgba[:, :, 3] = np.where(keep, 255, 0).astype(np.uint8)
    rows = np.any(keep, axis=1)
    cols = np.any(keep, axis=0)
    ys, xs = np.where(rows)[0], np.where(cols)[0]
    stats = {
        "cream_ref": [round(float(c), 2) for c in cream],
        "flood_frac": float(exterior.mean()),
        "bottom_cleared": int(cleared),
        "keep_frac": float(keep.mean()),
        "keep_bbox": [int(xs[0]), int(ys[0]), int(xs[-1]), int(ys[-1])],
        "keep_mean_rgb": [round(float(v), 2) for v in src_rgb[keep].mean(axis=0)],
        "center40_mean_rgb": [
            round(float(v), 2)
            for v in src_rgb[h // 2 - 20 : h // 2 + 20, w // 2 - 20 : w // 2 + 20].mean(
                axis=(0, 1)
            )
        ],
    }
    return rgba, stats


def scale_to_live(rgba: np.ndarray) -> np.ndarray:
    im = Image.fromarray(rgba, "RGBA")
    scaled = im.resize((OUT_W, OUT_H), Image.Resampling.LANCZOS)
    arr = np.array(scaled)
    # Clean fully-transparent texels (and nearly-zero fringe from the filter).
    arr[arr[:, :, 3] == 0, :3] = 0
    return arr


def write_compare(src_rgb: np.ndarray, out_rgba: np.ndarray, dest: Path) -> None:
    left = Image.fromarray(src_rgb, "RGB").resize((OUT_W, OUT_H), Image.Resampling.LANCZOS)
    right_rgba = Image.fromarray(out_rgba, "RGBA")
    bg = Image.new("RGB", (OUT_W, OUT_H), DARK_BG)
    bg.paste(right_rgba, (0, 0), right_rgba)

    label_h = 64
    gap = 16
    pad = 24
    canvas_w = pad + OUT_W + gap + OUT_W + pad
    canvas_h = pad + label_h + OUT_H + pad
    canvas = Image.new("RGB", (canvas_w, canvas_h), DARK_BG)
    canvas.paste(left, (pad, pad + label_h))
    canvas.paste(bg, (pad + OUT_W + gap, pad + label_h))

    draw = ImageDraw.Draw(canvas)
    font = None
    for index in (3, 4, 2, 0, 1):  # prefer TC / HK / SC
        try:
            font = ImageFont.truetype(FONT_PATH, 32, index=index)
            break
        except OSError:
            continue
    if font is None:
        font = ImageFont.load_default()
    labels = [
        (pad, "左：原圖（奶油底）Gemini-board-flat-1"),
        (pad + OUT_W + gap, "右：新透明深底（原圖像素保留）"),
    ]
    for x, text in labels:
        # shadow then fill, for contrast on either cream or dark
        draw.text((x + 8, pad + 14), text, font=font, fill=(0, 0, 0))
        draw.text((x + 6, pad + 12), text, font=font, fill=(245, 242, 235))
    dest.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(dest, "PNG")


def backup_live() -> Path:
    BACKUP_DIR.mkdir(parents=True, exist_ok=True)
    dest = BACKUP_DIR / "board-4x8.png"
    if dest.exists():
        print(f"BACKUP already present (kept): {dest}")
        return dest
    if not LIVE.exists():
        raise FileNotFoundError(LIVE)
    shutil.copy2(LIVE, dest)
    print(f"BACKUP wrote {dest}")
    return dest


def ensure_import_no_fix_alpha() -> None:
    imp = Path(str(LIVE) + ".import")
    if not imp.exists():
        print("WARN no .import yet; Godot will create one on next run")
        return
    text = imp.read_text()
    if "process/fix_alpha_border=true" in text:
        imp.write_text(text.replace("process/fix_alpha_border=true", "process/fix_alpha_border=false"))
        print("IMPORT set process/fix_alpha_border=false")
    elif "process/fix_alpha_border=false" in text:
        print("IMPORT already process/fix_alpha_border=false")
    else:
        print(f"WARN .import missing fix_alpha_border flag: {imp}")


def main() -> None:
    if not SRC.is_file():
        raise FileNotFoundError(SRC)
    src_sha = sha256(SRC)
    print(f"SRC {SRC} sha256={src_sha} bytes={SRC.stat().st_size}")
    if SRC_DOCS.is_file():
        docs_sha = sha256(SRC_DOCS)
        print(f"DOCS_COPY sha256={docs_sha} same={docs_sha == src_sha}")
    src_im = Image.open(SRC)
    print(f"SRC size={src_im.size} mode={src_im.mode}")
    if src_im.size != (1024, 572):
        print(f"WARN unexpected source size {src_im.size} (expected 1024x572)")
    src_rgb = np.array(src_im.convert("RGB"))

    rgba, stats = key_flat1(src_rgb)
    print("KEY", stats)
    out = scale_to_live(rgba)
    oh, ow = out.shape[:2]
    if (ow, oh) != (OUT_W, OUT_H):
        raise RuntimeError(f"unexpected output size {ow}x{oh}")
    a = out[:, :, 3]
    opq = a >= 250
    print(
        f"OUT {ow}x{oh} opaque={int(opq.sum())} mid={int(((a>0)&(a<250)).sum())} "
        f"trans={int((a==0).sum())}"
    )
    if opq.any():
        mean = out[opq, :3].mean(axis=0)
        print(f"OUT opaque mean RGB=[{mean[0]:.2f}, {mean[1]:.2f}, {mean[2]:.2f}]")
    # canvas-edge sanity
    edge = np.zeros(a.shape, bool)
    edge[:16] = True
    edge[-16:] = True
    edge[:, :16] = True
    edge[:, -16:] = True
    if a[edge].max() != 0:
        raise RuntimeError(f"canvas outer 16px not fully transparent (max a={int(a[edge].max())})")

    bak = backup_live()
    Image.fromarray(out, "RGBA").save(LIVE)
    print(f"WROTE {LIVE} sha256={sha256(LIVE)} bytes={LIVE.stat().st_size}")
    ensure_import_no_fix_alpha()
    write_compare(src_rgb, out, COMPARE)
    print(f"COMPARE {COMPARE} bytes={COMPARE.stat().st_size}")
    print("MAKE_BOARD_FLAT1_TRANSPARENT_DONE")


if __name__ == "__main__":
    main()

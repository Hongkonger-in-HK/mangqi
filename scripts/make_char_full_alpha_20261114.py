#!/usr/bin/env python3
"""Knock out the cream backdrop of official full-body character stills.

2026-11-14. Source is the locked Docs RGB stills (mode 444). Only an exterior
4-connected flood of the cream canvas is removed. Faces, hair, clothes, bags
and shoes are not redrawn, recolored, or retouched. The soft ground shadow may
recede with the flood; it is not painted back. Writes new RGBA assets; does
not overwrite Docs originals or other official home_map files.
"""
from __future__ import annotations

import hashlib
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path("/workspace/mangqi-godot")
DOCS = ROOT / "Docs/art_drafts/home_map_tournaments_20261113"
OUT_DIR = ROOT / "assets/ui/home_map"
THRESH = 34.0
PAD = 40

JOBS = [
    {
        "src": DOCS / "Gemini-金金.png",
        "md5": "7dd4d8559feb1d6e85fece5761764d4a",
        "out": OUT_DIR / "char-jinjin-full-alpha.png",
    },
    {
        "src": DOCS / "Gemini-阿雞.png",
        "md5": "c1e2f716b9852288729caa8404568247",
        "out": OUT_DIR / "char-aji-full-alpha.png",
    },
    {
        "src": DOCS / "Gemini-樂天.png",
        "md5": "293905e3cfa7965fa6e6ff18891ba2df",
        "out": OUT_DIR / "char-letian-full-alpha.png",
    },
    {
        "src": DOCS / "Gemini-阿隆哥.png",
        "md5": "a0a63e2938f2d25d89f6df26cfd60f51",
        "out": OUT_DIR / "char-along-full-alpha.png",
    },
]


def md5(path: Path) -> str:
    return hashlib.md5(path.read_bytes()).hexdigest()


def flood_exterior(walk: np.ndarray) -> np.ndarray:
    h, w = walk.shape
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


def knockout(rgb: np.ndarray) -> tuple[np.ndarray, dict]:
    h, w = rgb.shape[:2]
    corners = np.stack(
        [rgb[0, 0], rgb[0, w - 1], rgb[h - 1, 0], rgb[h - 1, w - 1]],
        axis=0,
    ).astype(np.float64)
    cream = corners.mean(axis=0)
    dist = np.linalg.norm(rgb.astype(np.float64) - cream, axis=2)
    exterior = flood_exterior(dist <= THRESH)
    keep = exterior == 0
    if not keep[h // 2, w // 2]:
        raise RuntimeError("flood leaked into figure centre")
    if keep[:16].any() or keep[-16:].any() or keep[:, :16].any() or keep[:, -16:].any():
        raise RuntimeError("canvas outer 16px is not fully transparent")
    ys, xs = np.where(keep)
    if xs.size == 0:
        raise RuntimeError("no keep pixels")
    bbox = [int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())]
    # Full-body stills occupy a tall central column; a tiny keep means a leak or miss.
    if keep.mean() < 0.10 or keep.mean() > 0.45:
        raise RuntimeError(f"unexpected keep fraction {keep.mean():.3f}")
    bw, bh = bbox[2] - bbox[0] + 1, bbox[3] - bbox[1] + 1
    if bh < 1400 or bw < 600:
        raise RuntimeError(f"keep bbox too small: {bbox} ({bw}x{bh})")

    rgba = np.zeros((h, w, 4), np.uint8)
    rgba[:, :, :3] = rgb
    rgba[:, :, 3] = np.where(keep, 255, 0).astype(np.uint8)

    x0 = max(0, bbox[0] - PAD)
    y0 = max(0, bbox[1] - PAD)
    x1 = min(w, bbox[2] + 1 + PAD)
    y1 = min(h, bbox[3] + 1 + PAD)
    cropped = rgba[y0:y1, x0:x1].copy()
    stats = {
        "cream_ref": [round(float(c), 2) for c in cream],
        "keep_frac": float(keep.mean()),
        "src_bbox": bbox,
        "crop": [x0, y0, x1, y1],
        "out_size": [int(cropped.shape[1]), int(cropped.shape[0])],
    }
    return cropped, stats


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for job in JOBS:
        src: Path = job["src"]
        dest: Path = job["out"]
        if not src.is_file():
            raise FileNotFoundError(src)
        got = md5(src)
        if got != job["md5"]:
            raise RuntimeError(f"source md5 mismatch for {src.name}: {got}")
        # Do not write if dest path is a known official filename.
        if dest.name.startswith("Gemini-"):
            raise RuntimeError(f"refusing to write official-style name {dest}")
        im = Image.open(src)
        if im.size != (2048, 2048) or im.mode != "RGB":
            raise RuntimeError(f"unexpected source {src.name} {im.size} {im.mode}")
        rgb = np.array(im)
        cropped, stats = knockout(rgb)
        Image.fromarray(cropped, "RGBA").save(dest)
        print(f"SRC {src.name} md5={got} mode=kept")
        print(f"OUT {dest} md5={md5(dest)} {stats}")
    print("MAKE_CHAR_FULL_ALPHA_DONE")


if __name__ == "__main__":
    main()

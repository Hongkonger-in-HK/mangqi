#!/usr/bin/env python3
"""Remove cream margin + bright AA/bevel fringe outside rounded board (2026-11-09).

Diagnosis: board-4x8.png opaque peach cream margin from Gemini-board-flat-1
composite + near-white paper AA rim + light bevel highlight at rounded edge →
jagged light halo on dark UI.

Fix: flood peach/paper/bright margin → clear; erode past bright bevel; clamp edge
RGB to mid wood (#B98C5A-ish); short alpha ramp. Also set import
fix_alpha_border=false. stack/4p checked — no same cream-margin disease; left
untouched (no 4p recolor overwrite).
"""
from __future__ import annotations
from pathlib import Path
import cv2
import numpy as np
from PIL import Image

ROOT = Path("/workspace/mangqi-godot")
FILL = np.array([185.0, 140.0, 90.0])


def has_cream_margin_disease(path: Path) -> bool:
    arr = np.array(Image.open(path).convert("RGBA"))
    h, w = arr.shape[:2]
    corners = [arr[0, 0], arr[0, w - 1], arr[h - 1, 0], arr[h - 1, w - 1]]

    def creamish(p):
        r, g, b, a = map(int, p)
        return a >= 250 and r >= 240 and g >= 200 and b >= 140 and b <= 180

    if not all(creamish(c) for c in corners):
        return False
    cy, cx = h // 2, w // 2
    return sum(int(v) for v in arr[cy, cx][:3]) / 3 < 160


def clean_board(path: Path) -> dict:
    src = np.array(Image.open(path).convert("RGBA"))
    h, w = src.shape[:2]
    R, G, B = (src[:, :, 0].astype(np.int16), src[:, :, 1].astype(np.int16), src[:, :, 2].astype(np.int16))
    lum = 0.3 * R + 0.59 * G + 0.11 * B
    peach = (R >= 240) & (G >= 195) & (G <= 230) & (B >= 130) & (B <= 175)
    paper = (R >= 230) & (G >= 220) & (B >= 195) & (lum >= 215)
    bright = (R >= 235) & (G >= 230) & (B >= 210) & (lum >= 220)
    walk = peach | paper | bright
    vis = np.zeros((h, w), np.uint8)
    st = []
    for y, x in [(0, 0), (0, w - 1), (h - 1, 0), (h - 1, w - 1),
                 (0, w // 2), (h - 1, w // 2), (h // 2, 0), (h // 2, w - 1)]:
        if walk[y, x]:
            vis[y, x] = 1
            st.append((y, x))
    while st:
        y, x = st.pop()
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not vis[ny, nx] and walk[ny, nx]:
                vis[ny, nx] = 1
                st.append((ny, nx))
    keep = (vis == 0).astype(np.uint8) * 255
    keep = cv2.erode(keep, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (15, 15)), 1)
    dist0 = cv2.distanceTransform(keep, cv2.DIST_L2, 5)
    near = (keep > 0) & (dist0 <= 10) & (lum >= 185)
    keep[near] = 0
    keep = cv2.erode(keep, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)), 1)
    if keep.mean() < 0.15 * 255:
        raise RuntimeError(f"keep too small for {path}")
    dist = cv2.distanceTransform(keep, cv2.DIST_L2, 5)
    al = np.clip(dist / 1.5, 0, 1)
    src_rgb = src[:, :, :3].astype(np.float32).copy()
    src_rgb[lum >= 190] = FILL
    t = np.clip((dist - 2.0) / 12.0, 0, 1)[:, :, None]
    blended = src_rgb * t + FILL.reshape(1, 1, 3) * (1.0 - t)
    edge_w = np.clip(dist / 8.0, 0, 1)[:, :, None]
    blended = blended * edge_w + FILL.reshape(1, 1, 3) * (1.0 - edge_w)
    out = np.zeros_like(src)
    out[:, :, :3] = np.clip(blended, 0, 255)
    out[:, :, 3] = np.clip(al * 255, 0, 255)
    out[out[:, :, 3] == 0, :3] = 0
    Image.fromarray(out.astype(np.uint8), "RGBA").save(path)
    bright_opq = int(((out[:, :, 0] >= 220) & (out[:, :, 1] >= 210) & (out[:, :, 3] >= 200)).sum())
    stats = {"path": str(path), "transparent_frac": float((out[:, :, 3] == 0).mean()), "bright_opaque": bright_opq}
    print("FIXED", stats)
    return stats


def main():
    classic = ROOT / "assets/board/board-4x8.png"
    bak = ROOT / "assets/board/_pre_white_edge_20261109/board-4x8.png"
    if bak.exists():
        Image.open(bak).save(classic)
    clean_board(classic)
    imp = Path(str(classic) + ".import")
    if imp.exists():
        t = imp.read_text().replace("process/fix_alpha_border=true", "process/fix_alpha_border=false")
        imp.write_text(t)
    for p in [
        ROOT / "assets/stack/board/board_4x4_wood_only.png",
        ROOT / "assets/stack/board/board_4x4_albedo.png",
        ROOT / "assets/stack/board/board_4x4_albedo_crisp.png",
        ROOT / "assets/board/board-4p-chuhe.png",
        ROOT / "assets/board/board-4p-hanjie.png",
    ]:
        if not p.exists():
            continue
        sick = has_cream_margin_disease(p)
        print(f"CHECK {p.name} cream_margin_disease={sick}")
        if sick:
            clean_board(p)
        else:
            print("  leave untouched (no cream-margin disease; no 4p recolor overwrite)")
    print("BOARD_WHITE_EDGE_FIX_DONE")


if __name__ == "__main__":
    main()

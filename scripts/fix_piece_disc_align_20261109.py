#!/usr/bin/env python3
"""Piece disc align (2026-11-09) — final simple path.

Source: `_pre_disc_align_20261109/` face backups (glyphs locked).
Template: current `hidden.png` / `piece_hidden_back.png` circular alpha.
- lishu: stamp template alpha onto backup RGB (outer diameter match; glyphs unchanged).
- stack face_*: detect top-face ellipse, remap onto template circle, stamp alpha.
Does not modify hidden / piece_hidden_back.
"""
from __future__ import annotations
import math
from pathlib import Path
import cv2
import numpy as np
from PIL import Image

ROOT = Path("/workspace/mangqi-godot")
LISHU = ROOT / "assets/pieces/lishu"
STACK = ROOT / "assets/stack/piece"
BAK_L = LISHU / "_pre_disc_align_20261109"
BAK_S = STACK / "_pre_disc_align_20261109"
SHOT = ROOT / "Docs/screenshots"
PREV = ROOT / "Docs/art_drafts/piece_style_locked_20261109"

LISHU_FACES = [
    "red-shi.png", "red-shi-advisor.png", "red-xiang.png", "red-ma.png",
    "red-pao.png", "red-ju.png", "red-bing.png", "red-zu.png", "red-bing_glyph.png",
    "black-jiang.png", "black-shi.png", "black-xiang.png", "black-ma.png",
    "black-pao.png", "black-ju.png", "black-zu.png",
]
STACK_FACES = [
    "face_red_shi.png", "face_red_shi_advisor.png", "face_red_xiang.png",
    "face_red_ma.png", "face_red_pao.png", "face_red_ju.png", "face_red_bing.png",
    "face_red_zu.png", "face_red_bing_glyph.png",
    "face_black_jiang.png", "face_black_shi.png", "face_black_xiang.png",
    "face_black_ma.png", "face_black_pao.png", "face_black_ju.png", "face_black_zu.png",
]

def template_alpha(path: Path, size: int) -> np.ndarray:
    im = Image.open(path).convert("RGBA")
    if im.size[0] != size:
        im = im.resize((size, size), Image.LANCZOS)
    return np.array(im)[:, :, 3]

def light_rim(rgb: np.ndarray) -> np.ndarray:
    s = rgb.shape[0]
    yy, xx = np.mgrid[0:s, 0:s].astype(np.float32)
    cx = cy = (s - 1) / 2.0
    r = s / 2.0 - 2.0
    t = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / r
    out = rgb.astype(np.float32)
    out -= (np.clip((t - 0.88) / 0.12, 0, 1) ** 2)[:, :, None] * 18.0
    return np.clip(out, 0, 255).astype(np.uint8)

def top_mask_and_side(rgb, alpha, is_red):
    R, G, B = rgb[:, :, 0].astype(np.int16), rgb[:, :, 1].astype(np.int16), rgb[:, :, 2].astype(np.int16)
    lum = rgb.mean(2)
    op = alpha > 128
    paint = (op & (R > 140) & (R > G + 30) & (R > B + 30)) if is_red else (op & (lum < 75) & (R < 100))
    side = (op & (~paint) & (lum < 140) & (R > 85) & ((R - B) > 40) & (G < 165)).astype(np.uint8) * 255
    cream = op & (side == 0) & (lum > 145)
    top = ((cream) | (paint)).astype(np.uint8) * 255
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
    top = cv2.morphologyEx(top, cv2.MORPH_CLOSE, k, 2)
    n, lab, st, _ = cv2.connectedComponentsWithStats(top, 8)
    best = 1 + int(np.argmax(st[1:, cv2.CC_STAT_AREA]))
    return (lab == best).astype(np.uint8) * 255, side

def fit_ell(mask):
    er = cv2.erode(mask, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3)), 1)
    cnts, _ = cv2.findContours(er, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    if not cnts:
        cnts, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    c = max(cnts, key=cv2.contourArea)
    (ex, ey), (ma, mi), ang = cv2.fitEllipse(c)
    return ((ex, ey), (ma + 4.0, mi + 4.0), ang)

def remap(rgb, ell, size):
    (ex, ey), (ma, mi), ang = ell
    ma *= 0.99
    mi *= 0.99
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    cx = cy = (size - 1) / 2.0
    rmax = size / 2.0 - 2.0
    nx = (xx - cx) / rmax
    ny = (yy - cy) / rmax
    th = math.radians(ang)
    c, s = math.cos(th), math.sin(th)
    sx = (ex + nx * (ma / 2) * c - ny * (mi / 2) * s).astype(np.float32)
    sy = (ey + nx * (ma / 2) * s + ny * (mi / 2) * c).astype(np.float32)
    return cv2.remap(rgb, sx, sy, cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REPLICATE)

def stamp(bak: Path, out: Path, tmpl: np.ndarray, do_remap: bool, is_red: bool) -> None:
    im = Image.open(bak).convert("RGBA")
    size = tmpl.shape[0]
    if im.size[0] != size:
        im = im.resize((size, size), Image.LANCZOS)
    arr = np.array(im)
    rgb, alpha = arr[:, :, :3], arr[:, :, 3]
    if do_remap:
        top, side = top_mask_and_side(rgb, alpha, is_red)
        src = rgb.copy()
        if int(side.sum()) > 200:
            bgr = cv2.inpaint(cv2.cvtColor(src, cv2.COLOR_RGB2BGR), side, 5, cv2.INPAINT_TELEA)
            src = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)
        ell = fit_ell(top)
        mapped = remap(src, ell, size)
        (ex, ey), (ma, mi), ang = ell
        print(f"  {out.name}: remap ell=({ex:.0f},{ey:.0f},{ma:.0f}x{mi:.0f})")
    else:
        mapped = rgb
        print(f"  {out.name}: alpha-only")
    mapped = light_rim(mapped)
    Image.fromarray(np.dstack([mapped, tmpl])).save(out)

def contacts() -> None:
    SHOT.mkdir(parents=True, exist_ok=True)
    c = Image.new("RGBA", (512 * 4, 512), (35, 35, 35, 255))
    for i, p in enumerate([BAK_L / "red-shi.png", LISHU / "red-shi.png", LISHU / "black-jiang.png", LISHU / "hidden.png"]):
        im = Image.open(p).convert("RGBA").resize((512, 512), Image.LANCZOS)
        c.paste(im, (i * 512, 0), im)
    c.save(SHOT / "piece_disc_align_classic_contact_20261109.png")
    c2 = Image.new("RGBA", (512 * 4, 512), (30, 30, 30, 255))
    for i, p in enumerate([BAK_S / "face_red_shi.png", STACK / "face_red_shi.png", STACK / "face_black_jiang.png", STACK / "piece_hidden_back.png"]):
        im = Image.open(p).convert("RGBA").resize((512, 512), Image.LANCZOS)
        c2.paste(im, (i * 512, 0), im)
    c2.save(SHOT / "piece_disc_align_stack_contact_20261109.png")

def main() -> None:
    ta_l = template_alpha(LISHU / "hidden.png", 512)
    ta_s = template_alpha(STACK / "piece_hidden_back.png", 1024)
    print("LISHU (alpha-only)")
    for n in LISHU_FACES:
        stamp(BAK_L / n, LISHU / n, ta_l, False, n.startswith("red-"))
    print("STACK (ellipse remap)")
    for n in STACK_FACES:
        stamp(BAK_S / n, STACK / n, ta_s, True, "red" in n)
    contacts()
    print("OK fix_piece_disc_align")

if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Produce top-down perfect-circle hidden backs for lishu + stack (2026-11-09).

Strategy:
- Sample / warp the BACK top-face wood from Gemini sheets (and from the
  pre-fix oval assets as secondary texture source).
- Output center-symmetric circular discs with transparent corners, no glyph,
  wood color temp aligned to flat-2 / 3d-1 BACK.
"""
from __future__ import annotations

import math
import shutil
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path("/workspace/mangqi-godot")
FLAT = ROOT / "Docs/art_drafts/piece_style_locked_20261109/Gemini-flat-2.png"
SHEET3D = ROOT / "Docs/art_drafts/piece_style_locked_20261109/Gemini-3d-1.png"
OUT_LISHU = ROOT / "assets/pieces/lishu/hidden.png"
OUT_STACK = ROOT / "assets/stack/piece/piece_hidden_back.png"
BAK_LISHU = ROOT / "assets/pieces/lishu/_pre_round_hidden_20261109/hidden.png"
BAK_STACK = ROOT / "assets/stack/piece/_pre_round_hidden_20261109/piece_hidden_back.png"
PREV = ROOT / "Docs/art_drafts/piece_style_locked_20261109"
FACE_LISHU = ROOT / "assets/pieces/lishu/red-shi.png"
FACE_STACK = ROOT / "assets/stack/piece/face_red_shi.png"


def circular_mask(size: int, inset: int = 1) -> Image.Image:
    m = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(m)
    d.ellipse([inset, inset, size - 1 - inset, size - 1 - inset], fill=255)
    return m


def wood_mask_bgr(bgr: np.ndarray) -> np.ndarray:
    hsv = cv2.cvtColor(bgr, cv2.COLOR_BGR2HSV)
    h, s, v = cv2.split(hsv)
    # warm brown wood: hue around red-yellow, mid-low value, some sat
    # OpenCV H: 0-180; brown ~5-25
    mask = (
        ((h < 28) | (h > 160))
        & (s > 40)
        & (v > 25)
        & (v < 170)
    ).astype(np.uint8) * 255
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, k, iterations=2)
    mask = cv2.morphologyEx(mask, cv2.MORPH_OPEN, k, iterations=1)
    return mask


def largest_component(mask: np.ndarray, prefer_xy=None) -> np.ndarray:
    nlab, labels, stats, cents = cv2.connectedComponentsWithStats(mask, 8)
    best = 0
    best_score = -1.0
    for lab in range(1, nlab):
        area = float(stats[lab, cv2.CC_STAT_AREA])
        if area < 800:
            continue
        score = area
        if prefer_xy is not None:
            ccx, ccy = cents[lab]
            d = math.hypot(ccx - prefer_xy[0], ccy - prefer_xy[1])
            score = area - d * 5.0
        if score > best_score:
            best_score = score
            best = lab
    if best == 0:
        raise RuntimeError("no wood component")
    return (labels == best).astype(np.uint8) * 255


def fit_top_ellipse(mask: np.ndarray):
    # erode to bias toward top face (drop thick side rim)
    er = cv2.erode(mask, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9)), iterations=2)
    ys, xs = np.where(er > 0)
    if len(xs) < 80:
        ys, xs = np.where(mask > 0)
    pts = np.column_stack([xs, ys]).astype(np.int32)
    if len(pts) < 5:
        raise RuntimeError("ellipse points missing")
    return cv2.fitEllipse(pts)


def ellipse_to_circle(rgb: np.ndarray, ell, out_size: int) -> np.ndarray:
    (ex, ey), (ma, mi), ang = ell
    yy, xx = np.mgrid[0:out_size, 0:out_size].astype(np.float32)
    cx = cy = (out_size - 1) / 2.0
    rmax = (out_size / 2.0) - 2.0
    nx = (xx - cx) / rmax
    ny = (yy - cy) / rmax
    theta = math.radians(ang)
    ex_axis = nx * (ma / 2.0)
    ey_axis = ny * (mi / 2.0)
    cos_t, sin_t = math.cos(theta), math.sin(theta)
    src_x = ex + ex_axis * cos_t - ey_axis * sin_t
    src_y = ey + ex_axis * sin_t + ey_axis * cos_t
    return cv2.remap(
        rgb,
        src_x.astype(np.float32),
        src_y.astype(np.float32),
        interpolation=cv2.INTER_LANCZOS4,
        borderMode=cv2.BORDER_REPLICATE,
    )


def procedural_grain(base_rgb: np.ndarray, size: int, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    grain = np.zeros((size, size), dtype=np.float32)
    for i, amp, freq, phase in [
        (0, 0.55, 8.5, 0.4),
        (1, 0.32, 16.0, 1.3),
        (2, 0.20, 27.0, 2.1),
        (3, 0.12, 42.0, 0.6),
    ]:
        warp = amp * (size * 0.03) * np.sin((xx / size) * freq * math.pi + phase)
        band = np.sin(((yy + warp) / size) * (freq * 1.6) * math.pi + i)
        grain += band * amp
    noise = cv2.GaussianBlur(rng.normal(0, 1, (size, size)).astype(np.float32), (0, 0), 1.4)
    grain = grain + 0.1 * noise
    grain = (grain - grain.min()) / (grain.max() - grain.min() + 1e-6)
    grain = (grain - 0.5) * 2.0
    out = base_rgb.astype(np.float32)
    for c, dark, light in zip(range(3), (22, 14, 10), (12, 9, 7)):
        out[:, :, c] -= grain.clip(0, 1) * dark
        out[:, :, c] += (-grain).clip(0, 1) * light * 0.45
    return np.clip(out, 0, 255).astype(np.uint8)


def add_rim_and_shading(rgb: np.ndarray, style: str) -> np.ndarray:
    size = rgb.shape[0]
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    cx = cy = (size - 1) / 2.0
    dist = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    r = size / 2.0 - 1.5
    t = dist / r
    out = rgb.astype(np.float32)
    # soft dome highlight
    dome = (1.0 - np.clip(t, 0, 1) ** 2) * (12.0 if style == "flat" else 16.0)
    out += dome[:, :, None]
    # outer rim
    rim = np.clip((t - 0.80) / 0.20, 0, 1) ** 2
    out -= rim[:, :, None] * (48.0 if style == "flat" else 62.0)
    # bottom AO
    ao = np.clip((yy - cy) / r, 0, 1) ** 1.6 * (14.0 if style == "flat" else 20.0)
    out -= ao[:, :, None]
    # crisp edge ring
    edge = np.exp(-((t - 0.965) ** 2) / (2 * 0.014**2))
    out -= edge[:, :, None] * (28.0 if style == "flat" else 40.0)
    if style == "stack":
        hx = (xx - cx) / r
        hy = (yy - cy) / r
        hi = np.clip(0.5 - 0.55 * (hx * 0.35 + hy * 0.75), 0, 1)
        hi *= (1.0 - np.clip((t - 0.82) / 0.18, 0, 1))
        out += hi[:, :, None] * np.array([18.0, 13.0, 9.0])
    return np.clip(out, 0, 255).astype(np.uint8)


def compose_disc(mapped: np.ndarray, mean_rgb: np.ndarray, out_size: int, style: str, seed: int) -> Image.Image:
    if mapped.shape[0] != out_size:
        mapped = cv2.resize(mapped, (out_size, out_size), interpolation=cv2.INTER_LANCZOS4)
    # solid base from mean wood, then blend mapped + procedural
    base = np.zeros((out_size, out_size, 3), dtype=np.uint8)
    base[:] = mean_rgb.astype(np.uint8)
    proc = procedural_grain(base, out_size, seed=seed)
    # reject near-black / near-white outliers in mapped
    mapped_f = mapped.astype(np.float32)
    lum = mapped_f.mean(axis=2)
    good = ((lum > 35) & (lum < 200)).astype(np.float32)
    good = cv2.GaussianBlur(good, (0, 0), 2.0)[:, :, None]
    mixed = good * mapped_f + (1.0 - good) * proc.astype(np.float32)
    # favor mapped grain where good
    rgb = (0.70 * mixed + 0.30 * proc.astype(np.float32)).astype(np.uint8)
    # shift mean toward target wood mean
    cur = rgb.reshape(-1, 3).mean(axis=0)
    shift = mean_rgb - cur
    rgb = np.clip(rgb.astype(np.float32) + shift * 0.85, 0, 255).astype(np.uint8)
    rgb = add_rim_and_shading(rgb, style)
    im = Image.fromarray(rgb, "RGB").convert("RGBA")
    mask = circular_mask(out_size, inset=1).filter(ImageFilter.GaussianBlur(radius=0.55))
    out = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
    out.paste(im, (0, 0))
    out.putalpha(mask)
    return out


def assert_round(im: Image.Image, name: str) -> None:
    a = np.array(im)
    alpha = a[:, :, 3]
    H, W = alpha.shape
    assert H == W == im.size[0]
    assert alpha[H // 2, W // 2] > 200
    for y, x in [(0, 0), (0, W - 1), (H - 1, 0), (H - 1, W - 1)]:
        assert alpha[y, x] < 20, f"{name} corner opaque"
    # no bright glyph-like blobs in center (sanity)
    center = a[H // 2 - 40 : H // 2 + 40, W // 2 - 40 : W // 2 + 40, :3]
    assert center.mean() < 160, f"{name} center too bright (glyph?)"
    radii = []
    cx = cy = H / 2.0
    for ang in range(0, 360, 10):
        rad = math.radians(ang)
        last = 0
        for t in range(1, H):
            x = int(round(cx + t * math.cos(rad)))
            y = int(round(cy + t * math.sin(rad)))
            if x < 0 or y < 0 or x >= W or y >= H or alpha[y, x] < 128:
                last = t - 1
                break
        radii.append(last)
    spread = float(max(radii) - min(radii))
    mean_r = float(np.mean(radii))
    print(f"  round-check {name}: mean_r={mean_r:.1f} spread={spread:.1f} meanRGB={a[:,:,:3][alpha>200].mean(axis=0)}")
    assert spread <= max(8.0, mean_r * 0.045), f"{name} not round spread={spread}"


def extract_from_backup_oval(bak_path: Path, out_size: int):
    """Use pre-fix oval asset: detect wood ellipse inside circular alpha, remap."""
    im = Image.open(bak_path).convert("RGBA")
    arr = np.array(im)
    rgb = arr[:, :, :3]
    alpha = arr[:, :, 3]
    # wood = opaque and not cream fringe
    wood = ((alpha > 180) & (rgb.mean(axis=2) < 160) & (rgb[:, :, 0] > 40)).astype(np.uint8) * 255
    wood = largest_component(wood, prefer_xy=(arr.shape[1] / 2, arr.shape[0] / 2))
    # build BGR for fit helpers
    bgr = cv2.cvtColor(rgb, cv2.COLOR_RGB2BGR)
    ell = fit_top_ellipse(wood)
    mapped = ellipse_to_circle(rgb, ell, out_size)
    ys, xs = np.where(wood > 0)
    mean = rgb[ys, xs].mean(axis=0)
    return mapped, mean, ell


def extract_from_sheet(sheet: Path, out_size: int, hint_xy, search_r: int):
    bgr = cv2.imread(str(sheet))
    h, w = bgr.shape[:2]
    hx, hy = hint_xy
    x0 = max(0, int(hx - search_r))
    y0 = max(0, int(hy - search_r))
    x1 = min(w, int(hx + search_r))
    y1 = min(h, int(hy + search_r))
    crop = bgr[y0:y1, x0:x1]
    mask = wood_mask_bgr(crop)
    mask = largest_component(mask, prefer_xy=(hx - x0, hy - y0))
    rgb = cv2.cvtColor(crop, cv2.COLOR_BGR2RGB)
    ell = fit_top_ellipse(mask)
    mapped = ellipse_to_circle(rgb, ell, out_size)
    ys, xs = np.where(mask > 0)
    mean = rgb[ys, xs].mean(axis=0)
    # also return full-sheet-relative ellipse for debug
    (ex, ey), axes, ang = ell
    ell_full = ((ex + x0, ey + y0), axes, ang)
    return mapped, mean, ell_full, rgb, mask


def build_flat() -> Image.Image:
    # Known BACK locus from sheet inspection (~1384,1362)
    mapped_s, mean_s, ell_s, rgb_crop, mask = extract_from_sheet(
        FLAT, 512, hint_xy=(1384, 1362), search_r=220
    )
    print(f"flat sheet ellipse={ell_s} mean={mean_s}")
    mapped_b, mean_b, ell_b = extract_from_backup_oval(BAK_LISHU, 512)
    print(f"flat backup ellipse={ell_b} mean={mean_b}")
    # Prefer backup oval warp (already cropped wood) blended with sheet mean color
    target_mean = 0.55 * mean_s + 0.45 * mean_b
    # If sheet mean is sane brown
    if not (50 < mean_s[0] < 180 and mean_s[0] > mean_s[2]):
        target_mean = mean_b
        print("flat: sheet mean rejected, using backup mean")
    disc = compose_disc(mapped_b, target_mean, 512, "flat", seed=11)
    assert_round(disc, "flat")
    # debug
    dbg = Image.new("RGBA", (512 * 3, 512), (40, 40, 40, 255))
    dbg.paste(disc, (0, 0), disc)
    bak = Image.open(BAK_LISHU).convert("RGBA").resize((512, 512), Image.LANCZOS)
    dbg.paste(bak, (512, 0), bak)
    face = Image.open(FACE_LISHU).convert("RGBA")
    dbg.paste(face, (1024, 0), face)
    dbg.save(PREV / "_hidden_round_debug_flat.png")
    return disc


def build_stack() -> Image.Image:
    # Known dark BACK ~ (471,1279) or (907,1267) — prefer darker leftish top-down-ish
    mapped_s, mean_s, ell_s, rgb_crop, mask = extract_from_sheet(
        SHEET3D, 1024, hint_xy=(500, 1280), search_r=260
    )
    print(f"stack sheet ellipse={ell_s} mean={mean_s}")
    mapped_b, mean_b, ell_b = extract_from_backup_oval(BAK_STACK, 1024)
    print(f"stack backup ellipse={ell_b} mean={mean_b}")
    target_mean = 0.6 * mean_s + 0.4 * mean_b
    if not (40 < mean_s[0] < 180):
        target_mean = mean_b
        print("stack: sheet mean rejected, using backup mean")
    # Prefer sheet warp if ellipse aspect not crazy; else backup
    (ex, ey), (ma, mi), ang = ell_s
    aspect = max(ma, mi) / max(1.0, min(ma, mi))
    mapped = mapped_s if aspect < 2.2 else mapped_b
    print(f"stack using {'sheet' if mapped is mapped_s else 'backup'} warp aspect={aspect:.2f}")
    disc = compose_disc(mapped, target_mean, 1024, "stack", seed=23)
    assert_round(disc, "stack")
    dbg = Image.new("RGBA", (512 * 3, 512), (30, 30, 30, 255))
    d512 = disc.resize((512, 512), Image.LANCZOS)
    dbg.paste(d512, (0, 0), d512)
    bak = Image.open(BAK_STACK).convert("RGBA").resize((512, 512), Image.LANCZOS)
    dbg.paste(bak, (512, 0), bak)
    face = Image.open(FACE_STACK).convert("RGBA").resize((512, 512), Image.LANCZOS)
    dbg.paste(face, (1024, 0), face)
    dbg.save(PREV / "_hidden_round_debug_stack.png")
    return disc


def main() -> None:
    # ensure backups exist
    for bak, src in [(BAK_LISHU, OUT_LISHU), (BAK_STACK, OUT_STACK)]:
        bak.parent.mkdir(parents=True, exist_ok=True)
        if not bak.exists():
            shutil.copy2(src, bak)
            print(f"backed up -> {bak}")

    flat = build_flat()
    flat.save(OUT_LISHU)
    print(f"wrote {OUT_LISHU}")

    stack = build_stack()
    stack.save(OUT_STACK)
    print(f"wrote {OUT_STACK}")

    contact = Image.new("RGBA", (512 * 4, 512), (30, 30, 30, 255))
    items = [
        flat.resize((512, 512), Image.LANCZOS),
        Image.open(FACE_LISHU).convert("RGBA").resize((512, 512), Image.LANCZOS),
        stack.resize((512, 512), Image.LANCZOS),
        Image.open(FACE_STACK).convert("RGBA").resize((512, 512), Image.LANCZOS),
    ]
    for i, im in enumerate(items):
        contact.paste(im, (i * 512, 0), im)
    contact.save(PREV / "_hidden_round_contact.png")
    print("OK fix_hidden_disc_round")


if __name__ == "__main__":
    main()

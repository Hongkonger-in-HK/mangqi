#!/usr/bin/env python3
"""四人盤淺木重上色：版式硬鎖現行 board-4p-*，只換米色底→flat-1 淺木色溫＋細木紋。

產出僅寫入 Docs/art_drafts/board_4p_wood_recolor_20261109/；不覆寫 assets。
滿版填色（對齊現行 4p 全幅矩形），不套用 flat-1 浮空圓角構圖。
"""
from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
SRC_DIR = ROOT / "assets" / "board"
FLAT_PATH = (
    ROOT
    / "Docs"
    / "art_drafts"
    / "board_style_locked_20261109"
    / "Gemini-board-flat-1.png"
)
OUT_DIR = ROOT / "Docs" / "art_drafts" / "board_4p_wood_recolor_20261109"
NAMES = ("board-4p-chuhe.png", "board-4p-hanjie.png")
TARGET_SIZE = (1280, 800)  # W,H
BRIEF_MEAN = np.array([245.0, 215.0, 155.0], dtype=np.float32)


def load_rgba(path: Path) -> np.ndarray:
    return np.array(Image.open(path).convert("RGBA"), dtype=np.float32)


def luminance(rgb: np.ndarray) -> np.ndarray:
    return 0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]


def build_wood_fill(flat_rgba: np.ndarray, size: tuple[int, int]) -> np.ndarray:
    """自 flat-1 木盤內側取樣，強抹格線後滿版拉伸至 1280×800。"""
    rgb = flat_rgba[..., :3].copy()
    lum = luminance(rgb)
    cool_light = (lum > 230.0) & ((rgb[..., 0] - rgb[..., 2]) < 30.0)
    ys, xs = np.where(~cool_light)
    y0, y1 = int(ys.min()), int(ys.max()) + 1
    x0, x1 = int(xs.min()), int(xs.max()) + 1
    pad_y = max(12, (y1 - y0) // 14)
    pad_x = max(12, (x1 - x0) // 14)
    y0 += pad_y
    y1 -= pad_y
    x0 += pad_x
    x1 -= pad_x
    crop = rgb[y0:y1, x0:x1].copy()
    clum = luminance(crop)
    wood_mask = clum > 185.0
    wood_mean = crop[wood_mask].mean(axis=0)

    img = Image.fromarray(np.clip(crop, 0, 255).astype(np.uint8), "RGB")
    b8 = np.array(img.filter(ImageFilter.GaussianBlur(radius=8)), dtype=np.float32)
    b24 = np.array(img.filter(ImageFilter.GaussianBlur(radius=24)), dtype=np.float32)
    darker = (b8.mean(axis=-1) - clum) > 8.0
    w = np.clip((clum - 160.0) / 50.0, 0.0, 1.0)
    w = np.where(darker, w * 0.15, w)[..., None]
    cleaned = crop * w + (0.35 * b8 + 0.65 * b24) * (1.0 - w)
    cleaned[clum < 160.0] = wood_mean

    med = np.array(
        Image.fromarray(np.clip(cleaned, 0, 255).astype(np.uint8), "RGB").filter(
            ImageFilter.MedianFilter(size=5)
        ),
        dtype=np.float32,
    )
    anom = np.linalg.norm(cleaned - wood_mean, axis=-1) > 35.0
    cleaned = np.where(anom[..., None], med, cleaned)

    tw, th = size
    ch, cw = cleaned.shape[:2]
    scale = max(tw / cw, th / ch) * 1.02
    nw, nh = int(round(cw * scale)), int(round(ch * scale))
    scaled = np.array(
        Image.fromarray(np.clip(cleaned, 0, 255).astype(np.uint8), "RGB").resize(
            (nw, nh), Image.Resampling.LANCZOS
        ),
        dtype=np.float32,
    )
    sy = max(0, (nh - th) // 2)
    sx = max(0, (nw - tw) // 2)
    fill = scaled[sy : sy + th, sx : sx + tw]
    if fill.shape[0] != th or fill.shape[1] != tw:
        fill = np.array(
            Image.fromarray(np.clip(fill, 0, 255).astype(np.uint8), "RGB").resize(
                size, Image.Resampling.LANCZOS
            ),
            dtype=np.float32,
        )

    cur = fill.mean(axis=(0, 1))
    target = 0.55 * cur + 0.45 * BRIEF_MEAN
    fill = np.clip(fill + (target - cur), 0, 255)

    yy = np.linspace(0, 48 * np.pi, th, dtype=np.float32)
    grain = (np.sin(yy) * 1.5 + np.sin(yy * 2.6) * 0.7)[:, None, None]
    rng = np.random.default_rng(20261109)
    noise = rng.normal(0.0, 1.0, size=(th, tw)).astype(np.float32)
    noise_img = Image.fromarray(
        np.clip(noise * 16 + 128, 0, 255).astype(np.uint8), "L"
    )
    noise_h = noise_img.resize((tw, max(2, th // 10)), Image.Resampling.BILINEAR).resize(
        (tw, th), Image.Resampling.BILINEAR
    )
    noise_h = (np.array(noise_h, dtype=np.float32) - 128.0) / 16.0
    fill = np.clip(fill + grain + noise_h[..., None] * 1.8, 0, 255)
    return fill


def ink_alpha(rgb: np.ndarray, cream: np.ndarray) -> np.ndarray:
    cream_lum = float(luminance(cream[None, None, :])[0, 0])
    a = (cream_lum - luminance(rgb)) / max(cream_lum - 35.0, 1.0)
    return np.clip(a, 0.0, 1.0)


def recolor(src_rgba: np.ndarray, wood: np.ndarray) -> np.ndarray:
    rgb = src_rgba[..., :3]
    alpha = src_rgba[..., 3:4]
    cream_mask = luminance(rgb) > 180.0
    cream = rgb[cream_mask].mean(axis=0) if cream_mask.any() else rgb.mean(axis=(0, 1))
    a = ink_alpha(rgb, cream)[..., None]
    out_rgb = wood * (1.0 - a) + rgb * a
    return np.concatenate([np.clip(out_rgb, 0, 255), alpha], axis=-1)


def contact_sheet(
    old: np.ndarray, new: np.ndarray, flat_path: Path, out_path: Path, label: str
) -> None:
    tw, th = 420, 262
    old_i = Image.fromarray(old[..., :3].astype(np.uint8)).resize(
        (tw, th), Image.Resampling.LANCZOS
    )
    new_i = Image.fromarray(new[..., :3].astype(np.uint8)).resize(
        (tw, th), Image.Resampling.LANCZOS
    )
    flat_i = Image.open(flat_path).convert("RGB").resize(
        (tw, th), Image.Resampling.LANCZOS
    )
    gap = 8
    sheet = Image.new("RGB", (tw * 3 + gap * 4, th + 36 + gap * 2), (40, 36, 32))
    for i, im in enumerate((old_i, new_i, flat_i)):
        sheet.paste(im, (gap + i * (tw + gap), gap + 28))
    draw = ImageDraw.Draw(sheet)
    for i, t in enumerate((f"old {label}", f"new {label}", "flat-1 ref")):
        draw.text((gap + i * (tw + gap) + 6, 6), t, fill=(240, 230, 210))
    sheet.save(out_path)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    flat = load_rgba(FLAT_PATH)
    wood = build_wood_fill(flat, TARGET_SIZE)
    print(f"wood fill mean RGB: {wood.mean(axis=(0, 1)).round(1)}")
    Image.fromarray(wood.astype(np.uint8), "RGB").save(OUT_DIR / "_wood_fill_preview.png")

    for name in NAMES:
        src = load_rgba(SRC_DIR / name)
        assert src.shape[1] == TARGET_SIZE[0] and src.shape[0] == TARGET_SIZE[1]
        out = recolor(src, wood)
        out_path = OUT_DIR / name
        Image.fromarray(out.astype(np.uint8), "RGBA").save(out_path)
        label = "chuhe" if "chuhe" in name else "hanjie"
        contact_sheet(
            src, out, FLAT_PATH, OUT_DIR / f"contact_{label}_old_new_flat1.png", label
        )
        lum_src = luminance(src[..., :3])
        print(
            f"{name}: {out_path} | "
            f"bg {out[..., :3][lum_src > 200].mean(0).round(1)} | "
            f"corner {out[0, 0, :3].round(1)}"
        )
    print(f"OUT_DIR={OUT_DIR}")
    print("assets untouched.")


if __name__ == "__main__":
    main()

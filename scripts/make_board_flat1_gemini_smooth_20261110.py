#!/usr/bin/env python3
"""Classic board: Gemini-board-flat-1-smooth-alpha → live board-4x8 (2026-11-10).

Source is already a smooth-rounded RGBA plate approved by Jacky.
Only LANCZOS-scale into the 1600×900 live slot. Do not redraw, recolor, or re-key.
"""
from __future__ import annotations

import hashlib
import shutil
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path("/workspace/mangqi-godot")
SRC = (
    ROOT
    / "Docs/art_drafts/board_flat1_gemini_smooth_20261110/Gemini-board-flat-1-smooth-alpha.png"
)
FLAT1 = Path("/workspace/mangqi-char-redesign/boards/gemini/Gemini-board-flat-1.png")
LIVE = ROOT / "assets/board/board-4x8.png"
BACKUP_DIR = ROOT / "assets/board/_pre_flat1_gemini_smooth_20261110"
COMPARE = ROOT / "Docs/screenshots/board_flat1_gemini_smooth_live_compare_20261110.png"

OUT_W, OUT_H = 1600, 900
DARK_BG = (28, 28, 36)
FONT_PATH = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def lanczos_rgba(im: Image.Image, size: tuple[int, int]) -> Image.Image:
    """LANCZOS in premultiplied alpha so the resampler does not pick up RGB from a=0."""
    src = im.convert("RGBA")
    arr = np.asarray(src).astype(np.float32)
    alpha = arr[:, :, 3] / 255.0
    premul = arr[:, :, :3] * alpha[:, :, None]
    packed = np.concatenate([premul, arr[:, :, 3:4]], axis=2)
    packed_u8 = np.clip(np.rint(packed), 0, 255).astype(np.uint8)
    scaled = Image.fromarray(packed_u8, "RGBA").resize(size, Image.Resampling.LANCZOS)
    out = np.asarray(scaled).astype(np.float32)
    a = out[:, :, 3]
    rgb = out[:, :, :3]
    un = np.zeros_like(rgb)
    mask = a > 0
    un[mask] = np.clip(rgb[mask] * 255.0 / a[mask, None], 0, 255)
    result = np.zeros(out.shape, np.uint8)
    result[:, :, :3] = np.clip(np.rint(un), 0, 255).astype(np.uint8)
    result[:, :, 3] = np.clip(np.rint(a), 0, 255).astype(np.uint8)
    # fully transparent texels: keep RGB cleared (not a re-key of the board body)
    result[result[:, :, 3] == 0, :3] = 0
    return Image.fromarray(result, "RGBA")


def write_compare(flat_rgb: Image.Image, live_rgba: Image.Image, dest: Path) -> None:
    left = flat_rgb.convert("RGB").resize((OUT_W, OUT_H), Image.Resampling.LANCZOS)
    bg = Image.new("RGB", (OUT_W, OUT_H), DARK_BG)
    bg.paste(live_rgba, (0, 0), live_rgba)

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
        (pad + OUT_W + gap, "右：新 live 深底（smooth-alpha 縮至 1600×900）"),
    ]
    for x, text in labels:
        draw.text((x + 8, pad + 14), text, font=font, fill=(0, 0, 0))
        draw.text((x + 6, pad + 12), text, font=font, fill=(245, 242, 235))
    dest.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(dest, "PNG")


def backup_live() -> Path:
    BACKUP_DIR.mkdir(parents=True, exist_ok=True)
    dest = BACKUP_DIR / "board-4x8.png"
    if dest.exists():
        print(f"BACKUP already present (kept): {dest} sha256={sha256(dest)}")
        return dest
    if not LIVE.exists():
        raise FileNotFoundError(LIVE)
    shutil.copy2(LIVE, dest)
    print(f"BACKUP wrote {dest} sha256={sha256(dest)} bytes={dest.stat().st_size}")
    return dest


def ensure_import_no_fix_alpha() -> None:
    imp = Path(str(LIVE) + ".import")
    if not imp.exists():
        print("WARN no .import yet; Godot will create one on next run")
        return
    text = imp.read_text()
    if "process/fix_alpha_border=true" in text:
        imp.write_text(
            text.replace("process/fix_alpha_border=true", "process/fix_alpha_border=false")
        )
        print("IMPORT set process/fix_alpha_border=false")
    elif "process/fix_alpha_border=false" in text:
        print("IMPORT already process/fix_alpha_border=false")
    else:
        print(f"WARN .import missing fix_alpha_border flag: {imp}")


def report_stats(arr: np.ndarray, tag: str) -> None:
    a = arr[:, :, 3]
    h, w = a.shape
    opq = a >= 250
    mid = (a > 0) & (a < 250)
    print(
        f"{tag} {w}x{h} opaque={int(opq.sum())} mid={int(mid.sum())} "
        f"trans={int((a == 0).sum())}"
    )
    if opq.any():
        mean = arr[opq, :3].mean(axis=0)
        print(f"{tag} opaque mean RGB=[{mean[0]:.2f}, {mean[1]:.2f}, {mean[2]:.2f}]")
    corners = [
        int(arr[0, 0, 3]),
        int(arr[0, w - 1, 3]),
        int(arr[h - 1, 0, 3]),
        int(arr[h - 1, w - 1, 3]),
    ]
    print(f"{tag} corner_alpha={corners}")
    # mid-edge alpha ramp (optional gradient report)
    for name, seq in (
        ("top", [int(a[y, w // 2]) for y in range(16)]),
        ("left", [int(a[h // 2, x]) for x in range(16)]),
        ("bot", [int(a[h - 1 - y, w // 2]) for y in range(16)]),
        ("right", [int(a[h // 2, w - 1 - x]) for x in range(16)]),
    ):
        print(f"{tag} edge_grad_{name}={seq}")


def main() -> None:
    if not SRC.is_file():
        raise FileNotFoundError(SRC)
    if not FLAT1.is_file():
        raise FileNotFoundError(FLAT1)
    src_im = Image.open(SRC)
    print(f"SRC {SRC} sha256={sha256(SRC)} bytes={SRC.stat().st_size}")
    print(f"SRC size={src_im.size} mode={src_im.mode}")
    if src_im.size != (2262, 1257):
        print(f"WARN unexpected source size {src_im.size} (expected 2262x1257)")
    if src_im.mode != "RGBA":
        raise RuntimeError(f"source must be RGBA, got {src_im.mode}")

    out_im = lanczos_rgba(src_im, (OUT_W, OUT_H))
    out = np.asarray(out_im)
    if out_im.size != (OUT_W, OUT_H):
        raise RuntimeError(f"unexpected output size {out_im.size}")
    report_stats(out, "OUT")
    if out[0, 0, 3] != 0 or out[0, -1, 3] != 0 or out[-1, 0, 3] != 0 or out[-1, -1, 3] != 0:
        raise RuntimeError("four corners are not fully transparent after scale")

    bak = backup_live()
    out_im.save(LIVE)
    print(f"WROTE {LIVE} sha256={sha256(LIVE)} bytes={LIVE.stat().st_size}")
    print(f"BACKUP_PATH {bak}")
    ensure_import_no_fix_alpha()

    flat = Image.open(FLAT1)
    write_compare(flat, out_im, COMPARE)
    print(f"COMPARE {COMPARE} bytes={COMPARE.stat().st_size}")
    print("MAKE_BOARD_FLAT1_GEMINI_SMOOTH_DONE")


if __name__ == "__main__":
    main()

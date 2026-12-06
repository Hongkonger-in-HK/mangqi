#!/usr/bin/env python3
"""Style C 現代極簡 login BG — full-bleed 4-corner cast (no corner text).

Variants A/B/C for Jacky. Default C → assets/ui/login_bg_corners.png
960×640; mid-bottom reserved for login UI.
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageEnhance

W, H = 960, 640
ROOT = Path(__file__).resolve().parents[1]
DRAFTS = ROOT / "Docs" / "art_drafts"
ASSETS = ROOT / "assets" / "ui"

BG = (18, 18, 20)
ACCENT = (120, 200, 180)
GOLD = (232, 196, 96)
TEAL = (108, 196, 188)
GREEN = (96, 196, 140)
CORAL = (232, 118, 112)
INK = (36, 36, 42)
WHITE = (248, 248, 250)


def mix(c0, c1, t: float):
    t = max(0.0, min(1.0, t))
    return tuple(int(c0[i] + (c1[i] - c0[i]) * t) for i in range(3))


def aa_ellipse(draw, bbox, fill=None, outline=None, width=1):
    draw.ellipse(bbox, fill=fill, outline=outline, width=width)


def soft_radial(size: int, color, strength=200, power=2.4) -> Image.Image:
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = im.load()
    cx = cy = (size - 1) / 2
    rmax = size / 2
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - cx, y - cy) / rmax
            if d >= 1:
                continue
            a = int(strength * ((1 - d) ** power))
            px[x, y] = (*color, a)
    return im


def gradient_circle(size: int, c_center, c_edge) -> Image.Image:
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = im.load()
    cx = cy = (size - 1) / 2
    rmax = size / 2 - 1
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - cx, y - cy) / rmax
            if d > 1:
                continue
            # slight top-left highlight
            hl = max(0.0, 1 - math.hypot(x - cx + rmax * 0.25, y - cy + rmax * 0.3) / (rmax * 1.4))
            col = mix(c_center, c_edge, d * 0.85)
            col = mix(col, WHITE, hl * 0.22)
            px[x, y] = (*col, 255)
    return im


def draw_atmosphere(variant: str) -> Image.Image:
    im = Image.new("RGB", (W, H), BG)
    # large soft color washes from each corner (Style C night stage)
    washes = [
        (GOLD, (-40, -40), 420),
        (TEAL, (W - 40, -40), 420),
        (GREEN, (-40, H + 20), 400),
        (CORAL, (W + 40, H + 20), 400),
    ]
    overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for col, (cx, cy), rad in washes:
        strength = {"A": 55, "B": 75, "C": 48}[variant]
        g = soft_radial(rad, col, strength=strength, power=2.8)
        overlay.paste(g, (int(cx - rad / 2), int(cy - rad / 2)), g)
    # mute wash over UI clear zone (center-bottom)
    clear = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    cd = ImageDraw.Draw(clear)
    cd.rounded_rectangle([200, 250, W - 200, H - 8], radius=40, fill=(18, 18, 20, 160))
    clear = clear.filter(ImageFilter.GaussianBlur(28))
    overlay = Image.alpha_composite(overlay, clear)

    base = im.convert("RGBA")
    base = Image.alpha_composite(base, overlay)

    # faint micro-grid outside UI zone
    grid = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gp = grid.load()
    for y in range(24, H, 40):
        for x in range(24, W, 40):
            if 210 < x < W - 210 and y > 260:
                continue
            gp[x, y] = (*ACCENT, 28)
    base = Image.alpha_composite(base, grid)

    # subtle center spotlight (above UI)
    spot = soft_radial(520, (40, 48, 52), strength=40, power=2.0)
    base.paste(spot, (W // 2 - 260, 40), spot)

    # top ornamental line + 4 dots (no text)
    d = ImageDraw.Draw(base)
    if variant != "B":
        d.line([(240, 42), (W // 2 - 70, 42)], fill=(*ACCENT, 70), width=1)
        d.line([(W // 2 + 70, 42), (W - 240, 42)], fill=(*ACCENT, 70), width=1)
    for i in range(4):
        x = W // 2 - 48 + i * 32
        d.ellipse([x - 4, 38, x + 4, 46], outline=(*mix(ACCENT, WHITE, 0.3), 160), width=1)

    return base.convert("RGB")


def bust_silhouette(w: int, h: int, color, accent) -> Image.Image:
    """Shoulders + neck under head — flat modern."""
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # soft shadow
    sh = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    sd.ellipse([w * 0.15, h * 0.55, w * 0.85, h * 0.95], fill=(0, 0, 0, 60))
    sh = sh.filter(ImageFilter.GaussianBlur(8))
    im = Image.alpha_composite(im, sh)
    d = ImageDraw.Draw(im)
    # torso ellipse
    body = mix(color, INK, 0.35)
    d.ellipse([w * 0.08, h * 0.42, w * 0.92, h * 1.15], fill=(*body, 255))
    # collar accent arc
    d.arc([w * 0.28, h * 0.38, w * 0.72, h * 0.72], 200, 340, fill=(*accent, 200), width=3)
    return im


def character(kind: str, scale: float = 1.0) -> Image.Image:
    """Half-body mascot, 2× then will be placed. No text."""
    S = int(280 * scale)
    canvas = Image.new("RGBA", (S, S), (0, 0, 0, 0))

    palettes = {
        "jinjin": (mix(GOLD, (60, 50, 30), 0.25), GOLD, mix(GOLD, WHITE, 0.15)),
        "aji": (mix(TEAL, (20, 40, 45), 0.3), TEAL, mix(TEAL, WHITE, 0.12)),
        "letian": (mix(GREEN, (20, 40, 30), 0.3), GREEN, mix(GREEN, WHITE, 0.1)),
        "longge": (mix(CORAL, (50, 25, 30), 0.28), CORAL, mix(CORAL, WHITE, 0.08)),
    }
    skin, accent, skin_hi = palettes[kind]

    # bust
    bust = bust_silhouette(S, S, mix(skin, INK, 0.15), accent)
    canvas = Image.alpha_composite(canvas, bust)

    # head
    hr = int(S * 0.28)
    head_size = hr * 2
    head = gradient_circle(head_size, skin_hi, skin)
    # outline ring
    ring = Image.new("RGBA", (head_size + 8, head_size + 8), (0, 0, 0, 0))
    rd = ImageDraw.Draw(ring)
    rd.ellipse([2, 2, head_size + 5, head_size + 5], outline=(*accent, 230), width=4)
    hx = (S - head_size) // 2
    hy = int(S * 0.12)
    canvas.paste(ring, (hx - 4, hy - 4), ring)
    canvas.paste(head, (hx, hy), head)

    d = ImageDraw.Draw(canvas)
    cx, cy = S // 2, hy + hr

    # eyes with soft lids
    eye_y = cy - hr * 0.08
    eye_dx = hr * 0.32
    er = max(3, int(hr * 0.09))
    for ex in (cx - eye_dx, cx + eye_dx):
        d.ellipse([ex - er, eye_y - er, ex + er, eye_y + er], fill=(*INK, 255))
        d.ellipse([ex - er * 0.5, eye_y - er * 0.9, ex + er * 0.1, eye_y - er * 0.2], fill=(255, 255, 255, 200))

    # smile
    d.arc(
        [cx - hr * 0.34, cy + hr * 0.08, cx + hr * 0.34, cy + hr * 0.48],
        25,
        155,
        fill=(*INK, 230),
        width=3,
    )

    # kind props
    if kind == "jinjin":
        # gold spark dots
        for i in range(7):
            ang = -math.pi * 0.15 + i * (math.pi * 1.3 / 6)
            px = cx + math.cos(ang) * hr * 0.82
            py = cy + math.sin(ang) * hr * 0.82
            rr = 3 + (i % 2)
            d.ellipse([px - rr, py - rr, px + rr, py + rr], fill=(*GOLD, 230))
        # tiny flat crown
        crown = [
            (cx - 22, hy + 18),
            (cx - 14, hy + 2),
            (cx - 4, hy + 14),
            (cx + 4, hy + 0),
            (cx + 14, hy + 14),
            (cx + 22, hy + 2),
            (cx + 28, hy + 20),
        ]
        d.polygon(crown, fill=(*mix(GOLD, WHITE, 0.2), 240))
    elif kind == "aji":
        # comb
        comb = [
            (cx - 10, hy + 22),
            (cx - 4, hy + 2),
            (cx + 4, hy + 16),
            (cx + 12, hy + 0),
            (cx + 18, hy + 18),
            (cx + 8, hy + 26),
        ]
        d.polygon(comb, fill=(*CORAL, 255))
        # beak
        d.polygon([(cx + 4, cy), (cx + 26, cy + 6), (cx + 4, cy + 14)], fill=(*GOLD, 255))
        # blank peek-disc badge on chest
        bx, by = cx + int(S * 0.18), int(S * 0.62)
        br = 16
        d.ellipse([bx - br, by - br, bx + br, by + br], fill=(*WHITE, 240), outline=(*TEAL, 255), width=3)
        d.ellipse([bx - 6, by - 6, bx + 6, by + 6], outline=(*TEAL, 160), width=2)
    elif kind == "letian":
        # orbiting blank discs (major-piece vibe)
        for i, rim in enumerate([(232, 95, 105), GOLD, (70, 70, 80)]):
            ang = -0.9 + i * 1.0
            px = cx + math.cos(ang) * hr * 1.15
            py = cy + math.sin(ang) * hr * 0.55
            br = 13
            d.ellipse([px - br, py - br, px + br, py + br], fill=(*WHITE, 245), outline=(*rim, 255), width=3)
    elif kind == "longge":
        # horns
        d.polygon([(cx - 30, hy + 30), (cx - 42, hy + 2), (cx - 16, hy + 24)], fill=(*CORAL, 255))
        d.polygon([(cx + 30, hy + 30), (cx + 42, hy + 2), (cx + 16, hy + 24)], fill=(*CORAL, 255))
        # undo chevron near chest
        ax, ay = cx - int(S * 0.02), int(S * 0.68)
        d.arc([ax - 20, ay - 10, ax + 20, ay + 22], 200, 340, fill=(*ACCENT, 230), width=3)
        d.polygon([(ax - 18, ay + 2), (ax - 30, ay + 12), (ax - 10, ay + 14)], fill=(*ACCENT, 230))

    # outer soft glow
    glow = soft_radial(int(S * 0.9), accent, strength=70, power=2.6)
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    out.paste(glow, ((S - glow.size[0]) // 2, int(S * 0.05)), glow)
    out = Image.alpha_composite(out, canvas)
    return out


def frame_for(variant: str, char: Image.Image, accent) -> Image.Image:
    pad = 16
    w = char.size[0] + pad * 2
    h = char.size[1] + pad * 2
    card = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(card)
    if variant == "A":
        d.rounded_rectangle([2, 2, w - 3, h - 3], radius=32, fill=(22, 22, 26, 200))
        d.rounded_rectangle([2, 2, w - 3, h - 3], radius=32, outline=(*accent, 170), width=2)
    elif variant == "B":
        # open — only soft floor ellipse
        floor = soft_radial(int(w * 0.85), accent, strength=50, power=2.2)
        card.paste(floor, ((w - floor.size[0]) // 2, h - floor.size[1] + 10), floor)
    else:  # C
        d.rounded_rectangle([4, 4, w - 5, h - 5], radius=40, fill=(20, 20, 24, 170))
        d.rounded_rectangle([4, 4, w - 5, h - 5], radius=40, outline=(*accent, 210), width=2)
        # corner ticks
        d.arc([10, 10, 50, 50], 180, 270, fill=(*accent, 140), width=2)
        d.arc([w - 50, h - 50, w - 10, h - 10], 0, 90, fill=(*accent, 140), width=2)
    card.paste(char, (pad, pad), char)
    return card


def generate(variant: str) -> Image.Image:
    base = draw_atmosphere(variant).convert("RGBA")
    scale = {"A": 0.72, "B": 0.82, "C": 0.74}[variant]
    specs = [
        ("jinjin", GOLD, "TL"),
        ("aji", TEAL, "TR"),
        ("letian", GREEN, "BL"),
        ("longge", CORAL, "BR"),
    ]
    for kind, accent, corner in specs:
        ch = character(kind, scale=scale)
        card = frame_for(variant, ch, accent)
        cw, chh = card.size
        margin = 6
        if corner == "TL":
            pos = (margin, margin)
        elif corner == "TR":
            pos = (W - cw - margin, margin)
        elif corner == "BL":
            pos = (margin, H - chh - margin)
        else:
            pos = (W - cw - margin, H - chh - margin)
        base.paste(card, pos, card)

    # final vignette
    vig = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    vp = vig.load()
    for y in range(H):
        for x in range(W):
            dx = (x - W / 2) / (W * 0.72)
            dy = (y - H * 0.42) / (H * 0.78)
            d = math.sqrt(dx * dx + dy * dy)
            if d > 0.85:
                a = int(min(140, (d - 0.85) * 280))
                vp[x, y] = (8, 8, 10, a)
    base = Image.alpha_composite(base, vig)
    out = base.convert("RGB")
    out = out.filter(ImageFilter.UnsharpMask(radius=1.4, percent=70, threshold=2))
    return out


def main():
    DRAFTS.mkdir(parents=True, exist_ok=True)
    ASSETS.mkdir(parents=True, exist_ok=True)
    old = ASSETS / "login_bg_corners.png"
    bak = DRAFTS / "login_bg_corners_procedural_old.png"
    if old.exists() and not bak.exists():
        Image.open(old).save(bak)
        print("ARCHIVED", bak)

    paths = {}
    for v in ("A", "B", "C"):
        img = generate(v)
        p = DRAFTS / f"login_bg_style_c_var{v}.png"
        img.save(p, optimize=True)
        paths[v] = p
        print("WROTE", p, img.size)

    default = paths["C"]
    Image.open(default).save(ASSETS / "login_bg_corners.png", optimize=True)
    Image.open(default).save(DRAFTS / "login_bg_corners.png", optimize=True)
    print("DEFAULT_WIRED", ASSETS / "login_bg_corners.png", "←", default.name)
    print("GEN_OK")


if __name__ == "__main__":
    main()

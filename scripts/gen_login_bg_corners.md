# login_bg_corners.png — Style C 四角投能

Higher-quality Style C 現代極簡 full-bleed login/home background (960×640).

## Layout (Jacky)
- **TL** 金金 · **TR** 阿雞 · **BL** 樂天 · **BR** 阿隆哥
- **No text** on corner art (hotspots are label-free in `home_ui.gd`)
- **Center-bottom clear** for mid-bottom login panel
- Style C palette (`#121214` base, teal accent washes)

## Variants (pick)
| ID | Draft | Notes |
|----|-------|-------|
| A | `Docs/art_drafts/login_bg_style_c_varA.png` | Rounded cards + softer panels |
| B | `Docs/art_drafts/login_bg_style_c_varB.png` | Open floating busts + stronger corner washes |
| **C ✅ default** | `Docs/art_drafts/login_bg_style_c_varC.png` | Geometric frames + ticks (most Style C) |

## Wiring
- Runtime asset: `assets/ui/login_bg_corners.png` (= Variant C)
- Loader: `scripts/ui/home_ui.gd` → `_load_login_bg_texture()`
- Regenerate: `python3 scripts/gen_login_bg_corners.py`
- Screenshot: `Docs/screenshots/login_bg_corners.png`
- Old procedural archive: `Docs/art_drafts/login_bg_corners_procedural_old.png`

> Note: Cursor `GenerateImage` was not available to the executor subagent; variants are vector/flat Style C illustration via PIL. Swap default by copying another `varX` over `assets/ui/login_bg_corners.png`.

# Fonts

- `mangqi-piece-kai-subset.ttf` — tiny subset of LXGW WenKai Medium for board pieces
  (glyphs: 暗帥仕相師將車馬炮士象卒兵 + digits). Generated with fonttools/pyftsubset.
  2026-11-09: 補「仕」；畫面紅將改顯「帥」（「師」仍保留於子集以相容舊字串）。
- `mangqi-ui-kai-subset.ttf` — UI CJK subset of LXGW WenKai Medium (~600KB) covering
  in-game Traditional Chinese labels (home / character select / classic·four·kam setup /
  HUD). Rebuild from upstream OFL `LXGWWenKai-Medium.ttf` if new UI glyphs are needed:
  collect unique CJK from `scripts/` + `scenes/`, then `pyftsubset` / fontTools Subsetter.
  Do **not** ship the full ~25MB Medium TTF in `assets/fonts/` (Web/Windows exclude it).

- `mangqi-ui-yuan-heavy-subset.ttf` — tiny subset of 源泉圓體 Heavy（GenSenRounded2 TC H, SIL OFL）
  for classic-HUD display type only: character names, clock, and skill-button labels.
  Do not use the project kai UI font to stand in for this rounded bold face.
  Do not change `project.godot` theme/custom_font or `MangqiArtTheme` (those stay kai).
  Rebuild from upstream `GenSenRounded2TC-H.otf` with fonttools/pyftsubset if new glyphs are needed.
  License: `OFL-GenSenRounded.txt`.

- License: see OFL.txt (LXGW WenKai / SIL OFL).

- 2026-11-13: school-table trial added UI glyphs to `mangqi-ui-yuan-heavy-subset.ttf` from the same upstream `GenSenRounded2TC-H.otf` (v2.100). Previous subset kept as `mangqi-ui-yuan-heavy-subset.ttf.bak_pre_school_table_20261113`. Added characters include 點擊開始、返回、學校／學界賽／全港／國際、稍後、玩家、單人遊戲、雙人、模式、經典、四人、立體、冚、難度、高、中、低. 「冚」is U+519A from this face (冖 over 山, middle vertical visible). Do not replace this subset with another family.

- 2026-11-14: added 「確定」（U+78BA U+5B9A）to the same 源泉圓體 Heavy subset from `GenSenRounded2TC-H.otf`, for the programmatic school-menu confirm button. Previous subset kept as `mangqi-ui-yuan-heavy-subset.ttf.bak_pre_confirm_20261114`. Do not change `project.godot` theme/custom_font.
- 2026-11-14: character-select cards needed 技能／介紹 and the four bios （金金／阿雞／樂天／阿隆哥；核對：把／窺車／這邊／大子／拉回）. Rebuilt `mangqi-ui-yuan-heavy-subset.ttf` from the same upstream `GenSenRounded2TC-H.otf` (`/tmp/hud-fonts/GenSenRounded2TC-H.otf`), keeping every existing glyph (including 冚 U+519A and 確定). Previous subset kept as `mangqi-ui-yuan-heavy-subset.ttf.bak_pre_char_cards_20261114`. Do not change `project.godot` theme/custom_font.

- 2026-11-14 晚：地圖提示「開發中」需「發」（U+767C，不是「发」U+53D1）。從同一套 `GenSenRounded2TC-H.otf` 重建 `mangqi-ui-yuan-heavy-subset.ttf`，保留既有全部字形（含冚 U+519A、體 U+9AD4、確定、角色卡介紹與全形問號 U+FF1F）。先前子集備份為 `mangqi-ui-yuan-heavy-subset.ttf.bak_pre_click_seats_20261114`。不要改 `project.godot` 主題字。

- 2026-11-14：Jacky iPad 選項缺「音」、座位名「超 Sai／Gemini／Grok」白框。從官方 OFL `LXGWWenKai-Medium.ttf`（v1.530，GitHub lxgw/LxgwWenKai）補 `mangqi-ui-kai-subset.ttf`：音 U+97F3，並掃 HUD／選項／對話後加 港 U+6E2F（全港賽）、紹 U+7D39（介紹）。從同一套 `/tmp/hud-fonts/GenSenRounded2TC-H.otf`（v2.100）重建 `mangqi-ui-yuan-heavy-subset.ttf`，保留既有全部字形（含冚 U+519A、體 U+9AD4、確定、發 U+767C、全形問號 U+FF1F、角色卡介紹用字），並補：音、超、效、關、規、則、行、動、認、輸、求、和、選、項、豆、包、隱，以及拉丁 A–Z、a–z（「超 Sai」「Gemini」「Grok」「GPT」「AI」）。先前子集備份為 `mangqi-ui-kai-subset.ttf.bak_pre_yin_ai_name_20261114` 與 `mangqi-ui-yuan-heavy-subset.ttf.bak_pre_yin_ai_name_20261114`。不要把完整約 25MB Medium 放進 `assets/fonts/`。不要改 `project.godot` 主題字，也不要把 sticker 改成回退到楷體。

- 2026-11-20：學校流程四人雙人對陣頁文案需「坐」（U+5750，「錯開坐」）。從官方 OFL `LXGWWenKai-Medium.ttf`（v1.530，GitHub lxgw/LxgwWenKai）補進 `mangqi-ui-kai-subset.ttf`，保留既有全部字形（含音 U+97F3、港、紹）。先前子集備份為 `mangqi-ui-kai-subset.ttf.bak_pre_zuo_pairing_20261120`（md5 04d552e5d7c6d6613f32c30517c18864）。不要把完整約 25MB Medium 放進 `assets/fonts/`。不要改 `project.godot` 主題字，也不要重做 11-14 計分／yuan 補字。

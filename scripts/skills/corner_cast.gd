## Phase-2 四角投能 — character catalog (Style C home corners).
## Runtime: MangqiCornerCastRuntime (peek / weighted flip / undo).
class_name MangqiCornerCast
extends RefCounted

enum Id { JINJIN, AJI, LETIAN, LONGGE }

## Screen corner for Style C home layout.
enum Corner { TOP_LEFT, TOP_RIGHT, BOTTOM_LEFT, BOTTOM_RIGHT }

const DEFAULT_ID := Id.JINJIN

## Catalog: id → display / skill meta (繁中).
static func catalog() -> Array:
	return [
		{
			"id": Id.JINJIN,
			"corner": Corner.TOP_LEFT,
			"name": "金金",
			"tagline": "棋力",
			"skill_label": "棋力",
			"desc": "他從不向棋盤借力，只憑算路把對手一步步逼入絕境。",
			"active": false,
			"uses_per_match": 0,
		},
		{
			"id": Id.AJI,
			"corner": Corner.TOP_RIGHT,
			"name": "阿雞",
			"tagline": "窺車",
			"skill_label": "窺車",
			"desc": "暗處裡他每局只有一次，卻能看穿一隻車藏在哪裡。",
			"active": true,
			"uses_per_match": 1,
		},
		{
			"id": Id.LETIAN,
			"corner": Corner.BOTTOM_LEFT,
			"name": "樂天",
			"tagline": "強運",
			"skill_label": "強運",
			"desc": "運氣站在他這邊，常在對方大棋旁翻出自己的大子。",
			"active": false,
			"uses_per_match": 0,
		},
		{
			"id": Id.LONGGE,
			"corner": Corner.BOTTOM_RIGHT,
			"name": "阿隆哥",
			"tagline": "回棋",
			"skill_label": "回棋",
			"desc": "走錯一步也不怕，每局一次把剛落的棋拉回上一手。",
			"active": true,
			"uses_per_match": 1,
		},
	]

static func entry(id: int) -> Dictionary:
	for e in catalog():
		if int(e["id"]) == id:
			return e
	return catalog()[0]

static func display_name(id: int) -> String:
	return str(entry(id)["name"])

static func tagline(id: int) -> String:
	return str(entry(id)["tagline"])

static func is_valid_id(id: int) -> bool:
	return id >= Id.JINJIN and id <= Id.LONGGE

static func corner_of(id: int) -> int:
	return int(entry(id)["corner"])

static func id_at_corner(corner: int) -> int:
	for e in catalog():
		if int(e["corner"]) == corner:
			return int(e["id"])
	return DEFAULT_ID

## 大賽對手名單與頭像。名字從 TSV 原樣寫入，不要手改。
class_name MangqiTournamentOpponents
extends RefCounted

const BUST_DIR := "res://assets/ui/tournament_opponents_20261203/"

const ROSTER: Array = [
	{
		"id": "學界01",
		"event": "XUEJIE",
		"name": "黃梓晴",
		"path": BUST_DIR + "學界01.png",
	},
	{
		"id": "學界02",
		"event": "XUEJIE",
		"name": "陳浩軒",
		"path": BUST_DIR + "學界02.png",
	},
	{
		"id": "學界03",
		"event": "XUEJIE",
		"name": "林詩琪",
		"path": BUST_DIR + "學界03.png",
	},
	{
		"id": "學界04",
		"event": "XUEJIE",
		"name": "張諾謙",
		"path": BUST_DIR + "學界04.png",
	},
	{
		"id": "學界05",
		"event": "XUEJIE",
		"name": "鄭愷怡",
		"path": BUST_DIR + "學界05.png",
	},
	{
		"id": "學界06",
		"event": "XUEJIE",
		"name": "李浩銘",
		"path": BUST_DIR + "學界06.png",
	},
	{
		"id": "學界07",
		"event": "XUEJIE",
		"name": "周詠彤",
		"path": BUST_DIR + "學界07.png",
	},
	{
		"id": "學界08",
		"event": "XUEJIE",
		"name": "吳天佑",
		"path": BUST_DIR + "學界08.png",
	},
	{
		"id": "學界09",
		"event": "XUEJIE",
		"name": "何穎心",
		"path": BUST_DIR + "學界09.png",
	},
	{
		"id": "學界10",
		"event": "XUEJIE",
		"name": "梁曜廷",
		"path": BUST_DIR + "學界10.png",
	},
	{
		"id": "全港01",
		"event": "QUANGANG",
		"name": "蔡承恩",
		"path": BUST_DIR + "全港01.png",
	},
	{
		"id": "全港02",
		"event": "QUANGANG",
		"name": "葉芷瑜",
		"path": BUST_DIR + "全港02.png",
	},
	{
		"id": "全港03",
		"event": "QUANGANG",
		"name": "馬俊熙",
		"path": BUST_DIR + "全港03.png",
	},
	{
		"id": "全港04",
		"event": "QUANGANG",
		"name": "鄧晞文",
		"path": BUST_DIR + "全港04.png",
	},
	{
		"id": "全港05",
		"event": "QUANGANG",
		"name": "許梓朗",
		"path": BUST_DIR + "全港05.png",
	},
	{
		"id": "全港06",
		"event": "QUANGANG",
		"name": "楊凱婷",
		"path": BUST_DIR + "全港06.png",
	},
	{
		"id": "全港07",
		"event": "QUANGANG",
		"name": "朱柏霖",
		"path": BUST_DIR + "全港07.png",
	},
	{
		"id": "全港08",
		"event": "QUANGANG",
		"name": "羅浠柔",
		"path": BUST_DIR + "全港08.png",
	},
	{
		"id": "全港09",
		"event": "QUANGANG",
		"name": "蕭文傑",
		"path": BUST_DIR + "全港09.png",
	},
	{
		"id": "全港10",
		"event": "QUANGANG",
		"name": "郭曉彤",
		"path": BUST_DIR + "全港10.png",
	},
	{
		"id": "國際01",
		"event": "GUOJI",
		"name": "Sophie Brennan",
		"path": BUST_DIR + "國際01.png",
	},
	{
		"id": "國際02",
		"event": "GUOJI",
		"name": "Callum Hayes",
		"path": BUST_DIR + "國際02.png",
	},
	{
		"id": "國際03",
		"event": "GUOJI",
		"name": "Camille Morel",
		"path": BUST_DIR + "國際03.png",
	},
	{
		"id": "國際04",
		"event": "GUOJI",
		"name": "宋景言",
		"path": BUST_DIR + "國際04.png",
	},
	{
		"id": "國際05",
		"event": "GUOJI",
		"name": "石田葵",
		"path": BUST_DIR + "國際05.png",
	},
	{
		"id": "國際06",
		"event": "GUOJI",
		"name": "Finley Shaw",
		"path": BUST_DIR + "國際06.png",
	},
	{
		"id": "國際07",
		"event": "GUOJI",
		"name": "Clara Meylan",
		"path": BUST_DIR + "國際07.png",
	},
	{
		"id": "國際08",
		"event": "GUOJI",
		"name": "Jonas Hartmann",
		"path": BUST_DIR + "國際08.png",
	},
	{
		"id": "國際09",
		"event": "GUOJI",
		"name": "Nina Cole",
		"path": BUST_DIR + "國際09.png",
	},
	{
		"id": "國際10",
		"event": "GUOJI",
		"name": "小川颯",
		"path": BUST_DIR + "國際10.png",
	},
]

static func ids_for_event(event_id: int) -> PackedStringArray:
	var ev := _event_key(event_id)
	var out := PackedStringArray()
	for row in ROSTER:
		if str(row["event"]) == ev:
			out.append(str(row["id"]))
	return out

static func _event_key(event_id: int) -> String:
	match event_id:
		MangqiTournamentProgress.EventId.QUANGANG:
			return "QUANGANG"
		MangqiTournamentProgress.EventId.GUOJI:
			return "GUOJI"
		_:
			return "XUEJIE"

static func is_valid_id(id: String) -> bool:
	for row in ROSTER:
		if str(row["id"]) == id:
			return true
	return false

static func belongs_to_event(id: String, event_id: int) -> bool:
	var ev := _event_key(event_id)
	for row in ROSTER:
		if str(row["id"]) == id:
			return str(row["event"]) == ev
	return false

# 畫面名。ROSTER["name"] 仍為 TSV 原樣，不要手改。
const DISPLAY_SHORT := {
	"國際01": "Sophie",
	"國際02": "Callum",
	"國際06": "Finley",
	"國際09": "Nina",
}


static func display_name(id: String) -> String:
	if DISPLAY_SHORT.has(id):
		return str(DISPLAY_SHORT[id])
	for row in ROSTER:
		if str(row["id"]) == id:
			return str(row["name"])
	return ""

static func bust_path(id: String) -> String:
	for row in ROSTER:
		if str(row["id"]) == id:
			return str(row["path"])
	return ""

static func all_names() -> PackedStringArray:
	var out := PackedStringArray()
	for row in ROSTER:
		out.append(str(row["name"]))
	return out

## Draw `count` distinct ids from that event’s 10. Uses the game RNG.
static func draw_ids(event_id: int, count: int) -> PackedStringArray:
	var pool := ids_for_event(event_id)
	var out := PackedStringArray()
	if pool.is_empty() or count <= 0:
		return out
	var idx := []
	for i in pool.size():
		idx.append(i)
	for i in range(idx.size() - 1, 0, -1):
		var j := randi() % (i + 1)
		var tmp = idx[i]
		idx[i] = idx[j]
		idx[j] = tmp
	for k in mini(count, idx.size()):
		out.append(pool[idx[k]])
	return out


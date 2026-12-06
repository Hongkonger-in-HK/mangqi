## 冚棋吃子托盤：沿用經典 MangqiClassicCapturedTray 的 v7 置中與 5×3 可見格。
## 盲吃只畫隸書暗背，不改經典腳本、不影響經典對局畫法。
class_name MangqiKamCapturedTray
extends MangqiClassicCapturedTray

func set_captured_pieces(pieces: Array) -> void:
	_data.clear()
	for p in pieces:
		if _data.size() >= DATA_CAPACITY:
			break
		if p is Dictionary:
			_data.append({
				"color": int(p.get("color", 0)),
				"type": int(p.get("type", 0)),
				"hidden": bool(p.get("hidden", false)),
			})
	_paint()

func _paint() -> void:
	for i in _slots.size():
		var s: Dictionary = _slots[i]
		var art: TextureRect = s["art"]
		var empty: TextureRect = s["empty"]
		if i < _data.size():
			var piece: Dictionary = _data[i]
			var path := PIECE_ART_DIR + "hidden.png" if bool(piece.get("hidden", false)) else _face_path(int(piece["color"]), int(piece["type"]))
			art.texture = _load_tex(path)
			art.visible = art.texture != null
			empty.visible = not art.visible
		else:
			art.texture = null
			art.visible = false
			empty.visible = true

func slot_is_hidden(i: int) -> bool:
	if i < 0 or i >= _data.size() or i >= _slots.size():
		return false
	return bool((_data[i] as Dictionary).get("hidden", false))

func slot_art_path(i: int) -> String:
	if i < 0 or i >= _data.size():
		return ""
	var piece: Dictionary = _data[i]
	if bool(piece.get("hidden", false)):
		return PIECE_ART_DIR + "hidden.png"
	return _face_path(int(piece["color"]), int(piece["type"]))

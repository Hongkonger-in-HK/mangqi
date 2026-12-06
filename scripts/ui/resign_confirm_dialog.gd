## Shared confirm card (認輸／大賽返回). Uses the in-match card and button style,
## not the engine default AcceptDialog. Does not enlarge HUD buttons.
class_name MangqiResignConfirmDialog
extends Control

signal confirmed
signal cancelled

var _label: Label
var confirm_btn: Button
var cancel_btn: Button
var _built: bool = false
var _open: bool = false

func _ready() -> void:
	if not _built:
		_build()
	if _open:
		visible = true
		move_to_front()

func _build() -> void:
	if _built:
		return
	_built = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not _open:
		visible = false
	z_index = 95
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.04, 0.03, 1)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", MangqiUx16Ui.cream_card_style())
	# 略加寬以免第一行被切；按鈕維持 120×44。
	card.custom_minimum_size = Vector2(520, 180)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	card.add_child(v)
	_label = Label.new()
	_label.text = MangqiUx16Ui.RESIGN_CONFIRM
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MangqiUx16Ui.apply_kai(_label, 22)
	_label.add_theme_color_override("font_color", Color(0.45, 0.08, 0.06))
	v.add_child(_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	confirm_btn = Button.new()
	confirm_btn.text = "確定"
	confirm_btn.custom_minimum_size = Vector2(120, 44)
	confirm_btn.focus_mode = Control.FOCUS_NONE
	MangqiUx16Ui.apply_match_action_button(confirm_btn)
	confirm_btn.pressed.connect(func() -> void:
		_open = false
		visible = false
		confirmed.emit()
	)
	row.add_child(confirm_btn)
	cancel_btn = Button.new()
	cancel_btn.text = "取消"
	cancel_btn.custom_minimum_size = Vector2(120, 44)
	cancel_btn.focus_mode = Control.FOCUS_NONE
	MangqiUx16Ui.apply_match_action_button(cancel_btn)
	cancel_btn.pressed.connect(func() -> void:
		_open = false
		visible = false
		cancelled.emit()
	)
	row.add_child(cancel_btn)

func prompt(text: String = "") -> void:
	if not _built:
		_build()
	if text != "":
		_label.text = text
	elif _label and _label.text == "":
		_label.text = MangqiUx16Ui.RESIGN_CONFIRM
	_open = true
	visible = true
	move_to_front()

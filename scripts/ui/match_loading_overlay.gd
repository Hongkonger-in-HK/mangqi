## Fullscreen loading plate with a real progress bar (not a frozen spinner).
## Opaque until dismissed so the match underneath cannot be seen or clicked.
class_name MangqiMatchLoadingOverlay
extends Control

var _bar: ProgressBar
var _label: Label
var _title: Label
var _fill: StyleBoxFlat

func _ready() -> void:
	_build()

func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 200
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = MangqiUx16Ui.opaque_dim_color()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	box.custom_minimum_size = Vector2(420, 0)
	center.add_child(box)
	_title = Label.new()
	_title.text = MangqiUx16Ui.LOADING_TITLE
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MangqiUx16Ui.apply_kai(_title, 28)
	_title.add_theme_color_override("font_color", Color(0.98, 0.92, 0.78))
	box.add_child(_title)
	_bar = ProgressBar.new()
	_bar.min_value = 0
	_bar.max_value = 100
	_bar.value = 0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(420, 22)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.18, 0.15, 0.12, 1)
	bg.set_corner_radius_all(6)
	_bar.add_theme_stylebox_override("background", bg)
	_fill = StyleBoxFlat.new()
	_fill.bg_color = Color(0.86, 0.72, 0.38, 1)
	_fill.set_corner_radius_all(6)
	_bar.add_theme_stylebox_override("fill", _fill)
	box.add_child(_bar)
	_label = Label.new()
	_label.text = "0%"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MangqiUx16Ui.apply_kai(_label, 18)
	_label.add_theme_color_override("font_color", Color(0.95, 0.90, 0.75))
	box.add_child(_label)

func set_title(text: String) -> void:
	if _title:
		_title.text = text

func set_progress(p: float) -> void:
	var pct := clampf(p, 0.0, 1.0)
	if _bar:
		_bar.value = pct * 100.0
	if _label:
		_label.text = "%d%%" % int(round(pct * 100.0))

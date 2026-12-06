## 4×4 stack board: Jacky rounded wood top (alpha) + wooden-thickness slab + stacked lishu discs; orbit camera.
## Pick hits piece meshes first (cell top selected). Classic/four 2D untouched.
class_name MangqiStackBoardView
extends SubViewportContainer

signal cell_clicked(x: int, y: int)

const CELL := 1.15
const PIECE_R := 0.42
const PIECE_H := 0.34
const BOARD_THICK := 0.42
const BOARD_Y := 0.0
const MAX_STACK := 5

const TEX_BOARD := "res://assets/stack/board/board_4x4_jacky_20261121.png"
const TEX_BOARD_WOOD := "res://assets/stack/board/board_4x4_wood_only.png"  # backup only; do not use as live albedo
const TEX_BOARD_FALLBACK := "res://assets/stack/board/board_4x4_albedo.png"  # backup only
const TEX_BOARD_LAYOUT := "res://assets/stack/board/board_4x4_layout.json"
const TEX_BOARD_SIDE := "res://assets/stack/board/board_wood_seamless.png"
const TEX_SIDE := "res://assets/stack/piece/piece_side_albedo.png"
const TEX_WOOD_TOP := "res://assets/stack/piece/piece_wood_top_albedo.png"
const TEX_HIDDEN := "res://assets/pieces/lishu/hidden.png"
const TEX_LISHU_DIR := "res://assets/pieces/lishu/"

const SELECT_EMISSIVE := Color(0.95, 0.85, 0.25)
const HIGHLIGHT := Color(0.35, 0.78, 0.62, 0.45)
const PEEK_MARK := Color(0.95, 0.35, 0.55, 0.7)
const WOOD_ROUGH := 0.78
const BOARD_ROUGH := 0.82
## board_4x4_layout.json 2026-11-21: Jacky baked-grid PNG; no programmatic overlay; pieces on CELL CENTERS
const BOARD_MARGIN := 0.06
const BOARD_USABLE := 1.0 - 2.0 * BOARD_MARGIN
const GRID_LINE_COLOR := Color(48.0 / 255.0, 34.0 / 255.0, 24.0 / 255.0)
const GRID_LINE_W := 0.034
const SIDE_ROUGH := 0.75
const FACE_ROUGH := 0.72

var board: MangqiStackBoard = null
var selected: Vector2i = Vector2i(-1, -1)
var highlights: Array = []
var peek_mark: Vector2i = Vector2i(-1, -1)
## Web／載入失敗時由 stack_main_ui 顯示繁中提示（不可白屏無聲）
var board_init_ok: bool = true
var board_init_error_zh: String = ""
signal board_init_failed(message_zh: String)
signal heavy_init_finished

## When true, SubViewport / mesh setup is spread across frames (school/tournament enter).
var use_deferred_init: bool = false
var heavy_init_done: bool = false
var _heavy_step: int = 0

var _vp: SubViewport
var _world: Node3D
var _cam: Camera3D
var _board_mesh: MeshInstance3D
var _board_top: MeshInstance3D
var _piece_root: Node3D
var _highlight_root: Node3D
var _pieces: Dictionary = {}  # "x,y,i" -> Node3D
var _orbit_yaw: float = 0.55
var _orbit_pitch: float = 0.95
var _orbit_dist: float = 7.2
var _orbit_target: Vector3 = Vector3(1.5 * CELL, 0.35, 1.5 * CELL)
var _dragging: bool = false
var _drag_button: int = -1
var _last_mouse: Vector2 = Vector2.ZERO
var _drag_moved: float = 0.0
var _default_yaw: float = 0.55
var _default_pitch: float = 0.95
var _default_dist: float = 7.2

var _tex_board: Texture2D
var _tex_board_side: Texture2D
var _tex_side: Texture2D
var _tex_wood_top: Texture2D
var _tex_hidden: Texture2D
var _tex_hidden_n: Texture2D
var _face_tex: Dictionary = {}  # "R_GENERAL" -> Texture2D
var _mat_side: StandardMaterial3D
var _mat_hidden: StandardMaterial3D
var _mat_wood_top: StandardMaterial3D
var _face_mats: Dictionary = {}  # key -> StandardMaterial3D
var _layout: Dictionary = {}
var _cell_uv_map: Dictionary = {}  # Vector2i(col,row) -> Vector2(u,v)
var _h_lines: Array = []  # layout horizontal_lines
var _v_lines: Array = []  # layout vertical_lines
var _grid_root: Node3D

func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(480, 420)
	if MangqiMatchAssetPreloader.prefer_deferred_stack:
		use_deferred_init = true
	_load_textures()
	# 關鍵紋理皆缺 → 視為初始化失敗（Web 匯出缺檔／載入阻）
	if _tex_board == null and _tex_side == null and _tex_wood_top == null:
		_mark_init_failed("立體棋盤載入失敗，請重整或改用桌面版。")
		return
	if use_deferred_init:
		_heavy_step = 0
		heavy_init_done = false
		set_process(true)
		return
	_build_viewport()
	if _vp == null or _cam == null or _world == null:
		_mark_init_failed("立體棋盤載入失敗，請重整或改用桌面版。")
		return
	_update_camera()
	heavy_init_done = true
	# Web：延遲再確認 SubViewport 紋理是否可用（避免白屏無聲）
	if OS.has_feature("web"):
		call_deferred("_web_verify_viewport")
	heavy_init_finished.emit()

func _process(_delta: float) -> void:
	if not use_deferred_init or heavy_init_done or not board_init_ok:
		return
	_advance_heavy_init()


func _advance_heavy_init() -> void:
	# Spread SubViewport / mesh work so the main thread is not stalled in one frame.
	if _heavy_step == 0:
		_build_viewport_shell()
		_heavy_step = 1
		return
	if _heavy_step == 1:
		_build_viewport_board_meshes()
		_heavy_step = 2
		return
	if _heavy_step == 2:
		_build_viewport_piece_roots()
		_update_camera()
		if _vp == null or _cam == null or _world == null:
			_mark_init_failed("立體棋盤載入失敗，請重整或改用桌面版。")
			set_process(false)
			return
		heavy_init_done = true
		set_process(false)
		if OS.has_feature("web"):
			call_deferred("_web_verify_viewport")
		heavy_init_finished.emit()


func _mark_init_failed(msg_zh: String) -> void:
	board_init_ok = false
	board_init_error_zh = msg_zh
	push_warning("MangqiStackBoardView init failed: " + msg_zh)
	board_init_failed.emit(msg_zh)

func _web_verify_viewport() -> void:
	if not board_init_ok:
		return
	if _vp == null:
		_mark_init_failed("立體棋盤載入失敗，請重整或改用桌面版。")
		return
	# SubViewport 無有效尺寸時 WebGL 常白屏
	if _vp.size.x < 2 or _vp.size.y < 2:
		# 容器尚未 layout 完再試一次
		await get_tree().process_frame
		await get_tree().process_frame
		if _vp != null and (_vp.size.x < 2 or _vp.size.y < 2):
			# 仍過小：給合理預設避免白屏；若仍無 texture 再報失敗
			_vp.size = Vector2i(640, 480)
		await get_tree().process_frame
	var tex = _vp.get_texture()
	if tex == null:
		_mark_init_failed("立體棋盤載入失敗，請重整或改用桌面版。")

func _load_textures() -> void:
	_load_board_layout()
	_tex_board = _load_face_tex(TEX_BOARD)
	_tex_board_side = _load_face_tex(TEX_BOARD_SIDE)
	_tex_side = _load_face_tex(TEX_SIDE)
	_tex_wood_top = _load_face_tex(TEX_WOOD_TOP)
	_tex_hidden = _load_face_tex(TEX_HIDDEN)
	# Classic live lishu (紅帥＝red-shi；紅仕＝red-shi-advisor). Reference only, do not rewrite those files.
	var face_map := {
		"R_%d" % MangqiPiece.Type.GENERAL: TEX_LISHU_DIR + "red-shi.png",
		"R_%d" % MangqiPiece.Type.CHARIOT: TEX_LISHU_DIR + "red-ju.png",
		"R_%d" % MangqiPiece.Type.HORSE: TEX_LISHU_DIR + "red-ma.png",
		"R_%d" % MangqiPiece.Type.CANNON: TEX_LISHU_DIR + "red-pao.png",
		"R_%d" % MangqiPiece.Type.ADVISOR: TEX_LISHU_DIR + "red-shi-advisor.png",
		"R_%d" % MangqiPiece.Type.ELEPHANT: TEX_LISHU_DIR + "red-xiang.png",
		"R_%d" % MangqiPiece.Type.SOLDIER: TEX_LISHU_DIR + "red-bing.png",
		"B_%d" % MangqiPiece.Type.GENERAL: TEX_LISHU_DIR + "black-jiang.png",
		"B_%d" % MangqiPiece.Type.CHARIOT: TEX_LISHU_DIR + "black-ju.png",
		"B_%d" % MangqiPiece.Type.HORSE: TEX_LISHU_DIR + "black-ma.png",
		"B_%d" % MangqiPiece.Type.CANNON: TEX_LISHU_DIR + "black-pao.png",
		"B_%d" % MangqiPiece.Type.ADVISOR: TEX_LISHU_DIR + "black-shi.png",
		"B_%d" % MangqiPiece.Type.ELEPHANT: TEX_LISHU_DIR + "black-xiang.png",
		"B_%d" % MangqiPiece.Type.SOLDIER: TEX_LISHU_DIR + "black-zu.png",
	}
	for k in face_map.keys():
		var t: Texture2D = _load_face_tex(face_map[k])
		if t == null and k == "R_%d" % MangqiPiece.Type.SOLDIER:
			t = _load_face_tex(TEX_LISHU_DIR + "red-zu.png")
		if t != null:
			_face_tex[k] = t
	_mat_side = _make_albedo_mat(_tex_side, SIDE_ROUGH, false)
	_mat_hidden = _make_albedo_mat(_tex_hidden, WOOD_ROUGH, true)
	_mat_wood_top = _make_albedo_mat(_tex_wood_top, WOOD_ROUGH, true)
	for k2 in _face_tex.keys():
		_face_mats[k2] = _make_albedo_mat(_face_tex[k2], FACE_ROUGH, true)



func _load_face_tex(path: String) -> Texture2D:
	var cached: Texture2D = MangqiMatchAssetPreloader.get_cached(path)
	if cached != null:
		return cached
	if ResourceLoader.exists(path):
		MangqiMatchAssetPreloader.note_sync_load(path)
		var res: Resource = load(path)
		if res is Texture2D:
			MangqiMatchAssetPreloader.cache[path] = res
			return res as Texture2D
	var img := Image.new()
	if img.load(ProjectSettings.globalize_path(path)) == OK:
		MangqiMatchAssetPreloader.note_sync_load(path)
		return ImageTexture.create_from_image(img)
	return null


func _load_board_layout() -> void:
	_layout.clear()
	_cell_uv_map.clear()
	_h_lines.clear()
	_v_lines.clear()
	if not ResourceLoader.exists(TEX_BOARD_LAYOUT):
		return
	var f := FileAccess.open(TEX_BOARD_LAYOUT, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	_layout = parsed
	if _layout.has("horizontal_lines") and typeof(_layout["horizontal_lines"]) == TYPE_ARRAY:
		_h_lines = _layout["horizontal_lines"]
	if _layout.has("vertical_lines") and typeof(_layout["vertical_lines"]) == TYPE_ARRAY:
		_v_lines = _layout["vertical_lines"]
	if _layout.has("cell_centers") and typeof(_layout["cell_centers"]) == TYPE_ARRAY:
		for c in _layout["cell_centers"]:
			if typeof(c) != TYPE_DICTIONARY:
				continue
			var col := int(c.get("col", -1))
			var row := int(c.get("row", -1))
			if col < 0 or row < 0:
				continue
			_cell_uv_map[Vector2i(col, row)] = Vector2(float(c.get("u", 0.5)), float(c.get("v", 0.5)))
	if _layout.has("line_color_rgb") and typeof(_layout["line_color_rgb"]) == TYPE_ARRAY:
		var rgb: Array = _layout["line_color_rgb"]
		if rgb.size() >= 3:
			# stored for overlay; GRID_LINE_COLOR const is default fallback
			pass

func _make_albedo_mat(tex: Texture2D, roughness: float, with_alpha: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.roughness = roughness
	m.metallic = 0.0
	if tex != null:
		m.albedo_texture = tex
		m.albedo_color = Color.WHITE
	else:
		m.albedo_color = Color("#C4A574")
	if with_alpha and tex != null:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.cull_mode = BaseMaterial3D.CULL_BACK
	return m

func _face_key(p: MangqiPiece) -> String:
	var side := "R" if p.color == MangqiPiece.ColorSide.RED else "B"
	return "%s_%d" % [side, int(p.type)]

func set_board(b: MangqiStackBoard) -> void:
	board = b
	if not board_init_ok:
		return
	_sync_visuals()

func set_selected(cell: Vector2i) -> void:
	selected = cell
	_sync_visuals()

func set_highlights(cells: Array) -> void:
	highlights = cells.duplicate()
	_rebuild_highlights()

func set_peek_mark(cell: Vector2i) -> void:
	peek_mark = cell
	_rebuild_highlights()

func refresh() -> void:
	if not board_init_ok:
		return
	_sync_visuals()

func rotate_yaw(delta: float) -> void:
	_orbit_yaw += delta
	_update_camera()

func reset_camera() -> void:
	_orbit_yaw = _default_yaw
	_orbit_pitch = _default_pitch
	_orbit_dist = _default_dist
	_update_camera()

func nudge_camera_for_shot(yaw_delta: float = 0.85) -> void:
	## Used by screenshot smoke: rotate view so before/after differ clearly.
	_orbit_yaw += yaw_delta
	_orbit_pitch = clampf(_orbit_pitch - 0.12, 0.35, 1.25)
	_update_camera()

func _build_viewport() -> void:
	_build_viewport_shell()
	_build_viewport_board_meshes()
	_build_viewport_piece_roots()


func _build_viewport_shell() -> void:
	if _vp != null:
		return
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.transparent_bg = true
	_vp.handle_input_locally = false
	_vp.physics_object_picking = false
	# Web／gl_compatibility：MSAA_2X 可能不穩 → 關閉；桌面維持 2X
	if OS.has_feature("web"):
		_vp.msaa_3d = Viewport.MSAA_DISABLED
	else:
		_vp.msaa_3d = Viewport.MSAA_2X
	add_child(_vp)

	_world = Node3D.new()
	_world.name = "StackWorld"
	_vp.add_child(_world)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.92, 0.88, 0.80)
	e.ambient_light_energy = 0.95
	env.environment = e
	_world.add_child(env)

	var light := DirectionalLight3D.new()
	light.light_energy = 1.35
	light.shadow_enabled = false
	light.rotation_degrees = Vector3(-48, 40, 0)
	_world.add_child(light)

	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.4
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-20, -80, 0)
	_world.add_child(fill)

	_cam = Camera3D.new()
	_cam.current = true
	_cam.fov = 36.0
	_world.add_child(_cam)


func _build_viewport_board_meshes() -> void:
	if _board_mesh != null:
		return
	var cx := (MangqiStackBoard.WIDTH - 1) * CELL * 0.5
	var cz := (MangqiStackBoard.HEIGHT - 1) * CELL * 0.5

	var play_w := MangqiStackBoard.WIDTH * CELL
	var play_d := MangqiStackBoard.HEIGHT * CELL

	# Visible wooden thickness under the rounded Jacky top. Sides: seamless wood.
	# Inset slightly so the square-corner-safe rounded slab stays inside the PNG alpha.
	_board_mesh = MeshInstance3D.new()
	var slab_inset := 0.02
	var slab_mesh := _make_rounded_slab_mesh(play_w - slab_inset * 2.0, play_d - slab_inset * 2.0, BOARD_THICK, 0.54)
	_board_mesh.mesh = slab_mesh
	var board_mat := StandardMaterial3D.new()
	board_mat.roughness = BOARD_ROUGH
	board_mat.metallic = 0.0
	if _tex_board_side != null:
		board_mat.albedo_texture = _tex_board_side
		board_mat.albedo_color = Color.WHITE
		board_mat.uv1_scale = Vector3(2.2, 1.0, 2.2)
	else:
		board_mat.albedo_color = Color("#6B4A2E")
	_board_mesh.material_override = board_mat
	_board_mesh.position = Vector3(cx, BOARD_Y - BOARD_THICK * 0.5, cz)
	_world.add_child(_board_mesh)

	# Top: Jacky rounded RGBA board (baked grid). Do not overlay programmatic lines.
	_board_top = MeshInstance3D.new()
	var top_plane := PlaneMesh.new()
	top_plane.size = Vector2(play_w, play_d)
	_board_top.mesh = top_plane
	var top_mat := StandardMaterial3D.new()
	top_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	top_mat.roughness = 1.0
	top_mat.metallic = 0.0
	top_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	top_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	top_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	top_mat.texture_repeat = false
	if _tex_board != null:
		top_mat.albedo_texture = _tex_board
		top_mat.albedo_color = Color.WHITE
	else:
		top_mat.albedo_color = Color("#8B6340")
	_board_top.material_override = top_mat
	_board_top.position = Vector3(cx, BOARD_Y + 0.012, cz)
	_world.add_child(_board_top)
	# Baked grid only — do not overlay programmatic lines or cell discs.


func _build_viewport_piece_roots() -> void:
	if _piece_root != null:
		return
	_piece_root = Node3D.new()
	_piece_root.name = "Pieces"
	_world.add_child(_piece_root)

	_highlight_root = Node3D.new()
	_highlight_root.name = "Highlights"
	_world.add_child(_highlight_root)



func _make_rounded_slab_mesh(width: float, depth: float, thick: float, radius: float) -> ArrayMesh:
	## Rounded-rect prism in local space, centered at origin, Y thickness `thick`.
	var hw := width * 0.5
	var hd := depth * 0.5
	var r := minf(radius, minf(hw, hd) - 0.001)
	var segs := 8
	var outline: PackedVector2Array = PackedVector2Array()
	var corners := [
		Vector2(hw - r, hd - r),
		Vector2(-hw + r, hd - r),
		Vector2(-hw + r, -hd + r),
		Vector2(hw - r, -hd + r),
	]
	for i in range(4):
		var start_ang := float(i) * PI * 0.5
		var c: Vector2 = corners[i]
		for s in range(segs):
			var ang := start_ang + float(s) / float(segs) * PI * 0.5
			outline.append(c + Vector2(cos(ang), sin(ang)) * r)
	var n := outline.size()
	var y_top := thick * 0.5
	var y_bot := -thick * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Top cap (Y-up, CCW from above)
	for i in range(n):
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % n]
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(a.x / width + 0.5, a.y / depth + 0.5))
		st.add_vertex(Vector3(a.x, y_top, a.y))
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(b.x / width + 0.5, b.y / depth + 0.5))
		st.add_vertex(Vector3(b.x, y_top, b.y))
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(Vector3(0.0, y_top, 0.0))
	# Bottom cap (Y-down)
	for i in range(n):
		var a2: Vector2 = outline[i]
		var b2: Vector2 = outline[(i + 1) % n]
		st.set_normal(Vector3.DOWN)
		st.set_uv(Vector2(a2.x / width + 0.5, a2.y / depth + 0.5))
		st.add_vertex(Vector3(a2.x, y_bot, a2.y))
		st.set_normal(Vector3.DOWN)
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(Vector3(0.0, y_bot, 0.0))
		st.set_normal(Vector3.DOWN)
		st.set_uv(Vector2(b2.x / width + 0.5, b2.y / depth + 0.5))
		st.add_vertex(Vector3(b2.x, y_bot, b2.y))
	# Sides
	var perim := 0.0
	for i in range(n):
		perim += outline[i].distance_to(outline[(i + 1) % n])
	var acc := 0.0
	for i in range(n):
		var a3: Vector2 = outline[i]
		var b3: Vector2 = outline[(i + 1) % n]
		var seg := a3.distance_to(b3)
		var outward := Vector3(b3.x - a3.x, 0.0, b3.y - a3.y).cross(Vector3.UP).normalized()
		# cross(side, UP): (dx,0,dz)×(0,1,0) = (-dz, 0, dx) — may need flip; check visually
		if outward.length() < 0.001:
			outward = Vector3(a3.x, 0.0, a3.y).normalized()
		else:
			outward = -outward  # (dz, 0, -dx) points outward for CCW outline
		var u0 := acc / maxf(perim, 0.001)
		var u1 := (acc + seg) / maxf(perim, 0.001)
		# quad: a_top, b_top, b_bot, a_bot
		var at := Vector3(a3.x, y_top, a3.y)
		var bt := Vector3(b3.x, y_top, b3.y)
		var bb := Vector3(b3.x, y_bot, b3.y)
		var ab := Vector3(a3.x, y_bot, a3.y)
		st.set_normal(outward); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(at)
		st.set_normal(outward); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(bt)
		st.set_normal(outward); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(bb)
		st.set_normal(outward); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(at)
		st.set_normal(outward); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(bb)
		st.set_normal(outward); st.set_uv(Vector2(u0, 1.0)); st.add_vertex(ab)
		acc += seg
	return st.commit()


func _add_grid_overlay() -> void:
	## Draw full 4×4 (outer+3 inner H/V = 16 cells) thin deep-brown lines in 3D.
	## Source of truth: board_4x4_layout.json horizontal_lines / vertical_lines UVs.
	if _grid_root != null and is_instance_valid(_grid_root):
		_grid_root.queue_free()
	_grid_root = Node3D.new()
	_grid_root.name = "GridOverlay"
	_world.add_child(_grid_root)

	var line_mat := StandardMaterial3D.new()
	var col := GRID_LINE_COLOR
	if _layout.has("line_color_rgb") and typeof(_layout["line_color_rgb"]) == TYPE_ARRAY:
		var rgb: Array = _layout["line_color_rgb"]
		if rgb.size() >= 3:
			col = Color(float(rgb[0]) / 255.0, float(rgb[1]) / 255.0, float(rgb[2]) / 255.0)
	line_mat.albedo_color = col
	line_mat.roughness = 1.0
	line_mat.metallic = 0.0
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var play := _board_play_size()
	var c := _board_center_xz()
	var y := BOARD_Y + 0.030
	var line_w := GRID_LINE_W
	var line_h := 0.014

	var h_src: Array = _h_lines
	var v_src: Array = _v_lines
	# Fallback: synthesize 5+5 UV edges from BOARD_MARGIN if layout missing
	if h_src.is_empty() or v_src.is_empty():
		h_src = []
		v_src = []
		for i in range(MangqiStackBoard.HEIGHT + 1):
			var vv := BOARD_MARGIN + float(i) * BOARD_USABLE / float(MangqiStackBoard.HEIGHT)
			h_src.append({"u0": BOARD_MARGIN, "u1": 1.0 - BOARD_MARGIN, "v": vv})
		for i2 in range(MangqiStackBoard.WIDTH + 1):
			var uu := BOARD_MARGIN + float(i2) * BOARD_USABLE / float(MangqiStackBoard.WIDTH)
			v_src.append({"u": uu, "v0": BOARD_MARGIN, "v1": 1.0 - BOARD_MARGIN})

	for hl in h_src:
		if typeof(hl) != TYPE_DICTIONARY:
			continue
		var u0 := float(hl.get("u0", BOARD_MARGIN))
		var u1 := float(hl.get("u1", 1.0 - BOARD_MARGIN))
		var vv2 := float(hl.get("v", 0.5))
		var x0 := c.x + (u0 - 0.5) * play.x
		var x1 := c.x + (u1 - 0.5) * play.x
		var wz := c.y + (vv2 - 0.5) * play.y
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(absf(x1 - x0) + line_w, line_h, line_w)
		m.mesh = b
		m.material_override = line_mat
		m.position = Vector3((x0 + x1) * 0.5, y, wz)
		_grid_root.add_child(m)

	for vl in v_src:
		if typeof(vl) != TYPE_DICTIONARY:
			continue
		var uu2 := float(vl.get("u", 0.5))
		var v0 := float(vl.get("v0", BOARD_MARGIN))
		var v1 := float(vl.get("v1", 1.0 - BOARD_MARGIN))
		var wx := c.x + (uu2 - 0.5) * play.x
		var z0 := c.y + (v0 - 0.5) * play.y
		var z1 := c.y + (v1 - 0.5) * play.y
		var m2 := MeshInstance3D.new()
		var b2 := BoxMesh.new()
		b2.size = Vector3(line_w, line_h, absf(z1 - z0) + line_w)
		m2.mesh = b2
		m2.material_override = line_mat
		m2.position = Vector3(wx, y, (z0 + z1) * 0.5)
		_grid_root.add_child(m2)

func _add_cell_soft_shadows() -> void:
	## Soft disc under each cell to suggest contact shadow / height readability.
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.03, 0.02, 0.16)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for x in MangqiStackBoard.WIDTH:
		for y in MangqiStackBoard.HEIGHT:
			var m := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = PIECE_R * 1.05
			cyl.bottom_radius = PIECE_R * 1.15
			cyl.height = 0.01
			cyl.radial_segments = 24
			m.mesh = cyl
			m.material_override = mat
			m.position = _cell_pos(x, y) + Vector3(0, 0.02, 0)
			_world.add_child(m)

func _board_play_size() -> Vector2:
	return Vector2(float(MangqiStackBoard.WIDTH) * CELL, float(MangqiStackBoard.HEIGHT) * CELL)

func _board_center_xz() -> Vector2:
	return Vector2((MangqiStackBoard.WIDTH - 1) * CELL * 0.5, (MangqiStackBoard.HEIGHT - 1) * CELL * 0.5)

## UV cell-center from layout cell_centers; fallback margin inset math.
func _cell_uv(col: int, row: int) -> Vector2:
	var key := Vector2i(col, row)
	if _cell_uv_map.has(key):
		return _cell_uv_map[key]
	var u := BOARD_MARGIN + (float(col) + 0.5) * BOARD_USABLE / float(MangqiStackBoard.WIDTH)
	var v := BOARD_MARGIN + (float(row) + 0.5) * BOARD_USABLE / float(MangqiStackBoard.HEIGHT)
	return Vector2(u, v)

## World XZ of a cell center; stack layers share this XZ and only raise Y.
func _cell_pos(x: int, y: int) -> Vector3:
	var uv := _cell_uv(x, y)
	var play := _board_play_size()
	var c := _board_center_xz()
	var wx := c.x + (uv.x - 0.5) * play.x
	var wz := c.y + (uv.y - 0.5) * play.y
	return Vector3(wx, BOARD_Y, wz)

func _sync_visuals() -> void:
	if _piece_root == null:
		return
	var live: Dictionary = {}
	if board != null:
		for x in MangqiStackBoard.WIDTH:
			for y in MangqiStackBoard.HEIGHT:
				var st: Array = board.stack_at(x, y)
				var n: int = st.size()
				for i in n:
					var key := "%d,%d,%d" % [x, y, i]
					live[key] = true
					var node: Node3D
					if _pieces.has(key):
						node = _pieces[key]
					else:
						node = _make_piece_node()
						_piece_root.add_child(node)
						_pieces[key] = node
					var p: MangqiPiece = st[i] as MangqiPiece
					var is_top := (i == n - 1)
					var is_sel := is_top and Vector2i(x, y) == selected
					_style_piece(node, p, is_sel, is_top)
					var y_off := PIECE_H * (float(i) + 0.5) + 0.03
					# Same cell-center XZ for every layer; only Y rises with stack index.
					node.position = _cell_pos(x, y) + Vector3(0, y_off, 0)
					node.set_meta("cell_x", x)
					node.set_meta("cell_y", y)
					node.set_meta("layer", i)
					node.set_meta("is_top", is_top)
	var to_del: Array = []
	for k in _pieces.keys():
		if not live.has(k):
			to_del.append(k)
	for k2 in to_del:
		var n2: Node = _pieces[k2]
		if is_instance_valid(n2):
			n2.queue_free()
		_pieces.erase(k2)
	_rebuild_highlights()

func _rebuild_highlights() -> void:
	if _highlight_root == null:
		return
	for c in _highlight_root.get_children():
		c.queue_free()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = HIGHLIGHT
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 1.0
	mat.emission_enabled = true
	mat.emission = Color(HIGHLIGHT.r, HIGHLIGHT.g, HIGHLIGHT.b)
	mat.emission_energy_multiplier = 0.4
	for h in highlights:
		var cell: Vector2i = h
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(CELL * 0.88, 0.04, CELL * 0.88)
		m.mesh = box
		m.material_override = mat
		var ht := 0.06
		if board != null:
			ht = float(board.height_at(cell.x, cell.y)) * PIECE_H + 0.08
		m.position = _cell_pos(cell.x, cell.y) + Vector3(0, ht, 0)
		_highlight_root.add_child(m)
	# Selection ring
	if selected.x >= 0 and board != null:
		var sel_mat := StandardMaterial3D.new()
		sel_mat.albedo_color = Color(SELECT_EMISSIVE.r, SELECT_EMISSIVE.g, SELECT_EMISSIVE.b, 0.55)
		sel_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sel_mat.emission_enabled = true
		sel_mat.emission = SELECT_EMISSIVE
		sel_mat.emission_energy_multiplier = 0.7
		var ring := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = PIECE_R * 1.18
		cyl.bottom_radius = PIECE_R * 1.18
		cyl.height = 0.03
		cyl.radial_segments = 28
		ring.mesh = cyl
		ring.material_override = sel_mat
		var sht := float(board.height_at(selected.x, selected.y)) * PIECE_H + 0.06
		ring.position = _cell_pos(selected.x, selected.y) + Vector3(0, sht, 0)
		_highlight_root.add_child(ring)
	# Peek mark (阿雞窺車，僅己見) — distinct pink ring above stack
	if peek_mark.x >= 0 and board != null and board.is_in_bounds(peek_mark.x, peek_mark.y):
		var peek_mat := StandardMaterial3D.new()
		peek_mat.albedo_color = Color(PEEK_MARK.r, PEEK_MARK.g, PEEK_MARK.b, 0.65)
		peek_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		peek_mat.emission_enabled = true
		peek_mat.emission = Color(PEEK_MARK.r, PEEK_MARK.g, PEEK_MARK.b)
		peek_mat.emission_energy_multiplier = 0.85
		var peek_ring := MeshInstance3D.new()
		var peek_cyl := CylinderMesh.new()
		peek_cyl.top_radius = PIECE_R * 1.28
		peek_cyl.bottom_radius = PIECE_R * 1.28
		peek_cyl.height = 0.04
		peek_cyl.radial_segments = 28
		peek_ring.mesh = peek_cyl
		peek_ring.material_override = peek_mat
		var pht := float(board.height_at(peek_mark.x, peek_mark.y)) * PIECE_H + 0.1
		peek_ring.position = _cell_pos(peek_mark.x, peek_mark.y) + Vector3(0, pht, 0)
		_highlight_root.add_child(peek_ring)

func _make_piece_node() -> Node3D:
	var root := Node3D.new()
	var cyl := MeshInstance3D.new()
	cyl.name = "Disc"
	var mesh := CylinderMesh.new()
	mesh.top_radius = PIECE_R
	mesh.bottom_radius = PIECE_R
	mesh.height = PIECE_H
	mesh.radial_segments = 28
	cyl.mesh = mesh
	root.add_child(cyl)

	# Top disc carries hidden / face / wood-top albedo (circular RGBA).
	# PlaneMesh on XZ so UV maps cleanly onto the circular face texture.
	var cap := MeshInstance3D.new()
	cap.name = "Cap"
	var cap_mesh := PlaneMesh.new()
	cap_mesh.size = Vector2(PIECE_R * 1.96, PIECE_R * 1.96)
	cap.mesh = cap_mesh
	cap.position = Vector3(0, PIECE_H * 0.5 + 0.012, 0)
	root.add_child(cap)

	# Fallback glyph only when face texture missing
	var label := Label3D.new()
	label.name = "Glyph"
	label.font_size = 48
	label.pixel_size = 0.0085
	label.outline_size = 12
	label.position = Vector3(0, PIECE_H * 0.5 + 0.04, 0)
	label.rotation_degrees = Vector3(-90, 0, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.visible = false
	root.add_child(label)
	return root

func _style_piece(node: Node3D, p: MangqiPiece, is_selected: bool, is_top: bool) -> void:
	var disc: MeshInstance3D = node.get_node("Disc")
	var cap: MeshInstance3D = node.get_node("Cap")
	var glyph: Label3D = node.get_node("Glyph")
	if p == null:
		return

	# Side always wood cylinder albedo
	var side_mat: StandardMaterial3D = _mat_side
	if side_mat == null:
		side_mat = StandardMaterial3D.new()
		side_mat.albedo_color = Color("#B08F5C")
		side_mat.roughness = SIDE_ROUGH
	if is_selected:
		var sel_side := side_mat.duplicate() as StandardMaterial3D
		sel_side.emission_enabled = true
		sel_side.emission = SELECT_EMISSIVE
		sel_side.emission_energy_multiplier = 0.35
		disc.material_override = sel_side
	else:
		disc.material_override = side_mat

	var cap_mat: StandardMaterial3D
	glyph.visible = false
	glyph.text = ""
	if not p.is_revealed:
		# Classic lishu hidden face on every layer so a stack still reads as pieces.
		cap_mat = _mat_hidden if _mat_hidden != null else _mat_wood_top
	else:
		var fk := _face_key(p)
		if _face_mats.has(fk):
			cap_mat = _face_mats[fk]
		elif _mat_wood_top != null:
			cap_mat = _mat_wood_top
			if is_top:
				glyph.visible = true
				glyph.text = p.display_name()
				if p.color == MangqiPiece.ColorSide.RED:
					glyph.modulate = Color("#A31E25")
					glyph.outline_modulate = Color(1, 0.92, 0.85)
				else:
					glyph.modulate = Color("#1A1A22")
					glyph.outline_modulate = Color(0.95, 0.95, 0.95)
		else:
			cap_mat = StandardMaterial3D.new()
			cap_mat.albedo_color = Color("#D4B888")
			cap_mat.roughness = WOOD_ROUGH
			if is_top:
				glyph.visible = true
				glyph.text = p.display_name()

	if is_selected and cap_mat != null:
		var sel_cap := cap_mat.duplicate() as StandardMaterial3D
		sel_cap.emission_enabled = true
		sel_cap.emission = SELECT_EMISSIVE
		sel_cap.emission_energy_multiplier = 0.55
		cap.material_override = sel_cap
	else:
		cap.material_override = cap_mat

func _update_camera() -> void:
	if _cam == null:
		return
	var cp := clampf(_orbit_pitch, 0.28, 1.28)
	_orbit_pitch = cp
	var offset := Vector3(
		sin(_orbit_yaw) * cos(cp),
		sin(cp),
		cos(_orbit_yaw) * cos(cp)
	) * _orbit_dist
	_cam.position = _orbit_target + offset
	_cam.look_at(_orbit_target + Vector3(0, 0.25, 0), Vector3.UP)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_orbit_dist = clampf(_orbit_dist - 0.35, 4.5, 14.0)
			_update_camera()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_orbit_dist = clampf(_orbit_dist + 0.35, 4.5, 14.0)
			_update_camera()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			if mb.pressed:
				_dragging = true
				_drag_button = mb.button_index
				_last_mouse = mb.position
				_drag_moved = 0.0
				accept_event()
			elif _drag_button == mb.button_index:
				_dragging = false
				_drag_button = -1
				accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging = true
				_drag_button = MOUSE_BUTTON_LEFT
				_last_mouse = mb.position
				_drag_moved = 0.0
				accept_event()
			elif _drag_button == MOUSE_BUTTON_LEFT:
				var was_drag := _drag_moved > 8.0
				_dragging = false
				_drag_button = -1
				if not was_drag:
					_try_pick(mb.position)
				accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		var d: Vector2 = mm.position - _last_mouse
		_last_mouse = mm.position
		_drag_moved += d.length()
		# Left-drag only orbits after threshold; right/middle always
		if _drag_button != MOUSE_BUTTON_LEFT or _drag_moved > 8.0:
			_orbit_yaw -= d.x * 0.009
			_orbit_pitch += d.y * 0.009
			_update_camera()
		accept_event()

func _try_pick(local_pos: Vector2) -> void:
	if _cam == null or _vp == null:
		return
	# Map Control-local → SubViewport pixels
	var vp_size := Vector2(_vp.size)
	if vp_size.x < 1.0 or vp_size.y < 1.0:
		vp_size = size
	var scale_x := vp_size.x / maxf(size.x, 1.0)
	var scale_y := vp_size.y / maxf(size.y, 1.0)
	var vp_pos := Vector2(local_pos.x * scale_x, local_pos.y * scale_y)
	var from := _cam.project_ray_origin(vp_pos)
	var dir := _cam.project_ray_normal(vp_pos)
	# 1) Prefer mesh hit on piece cylinders (select that cell's TOP; non-top click still selects top).
	var best_t := 1.0e30
	var best_cell := Vector2i(-1, -1)
	for key in _pieces.keys():
		var node: Node3D = _pieces[key] as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var parts: PackedStringArray = str(key).split(",")
		if parts.size() < 2:
			continue
		var px := int(parts[0])
		var py := int(parts[1])
		var t_hit := _ray_hit_piece_cylinder(from, dir, node.position)
		if t_hit >= 0.0 and t_hit < best_t:
			best_t = t_hit
			best_cell = Vector2i(px, py)
	if best_cell.x >= 0:
		cell_clicked.emit(best_cell.x, best_cell.y)
		return
	# 2) Fallback: board-plane pick only for destination / empty cells (not preferred for selection).
	if absf(dir.y) < 0.0001:
		return
	var plane_y := BOARD_Y + 0.05
	var t: float = (plane_y - from.y) / dir.y
	if t < 0.0:
		return
	var hit: Vector3 = from + dir * t
	var play := _board_play_size()
	var c := _board_center_xz()
	var u := (hit.x - c.x) / play.x + 0.5
	var v := (hit.z - c.y) / play.y + 0.5
	var cell := _cell_from_uv(u, v)
	if cell.x < 0:
		return
	cell_clicked.emit(cell.x, cell.y)


func _cell_from_uv(u: float, v: float) -> Vector2i:
	# Prefer baked grid line UVs so pieces sit in the painted squares.
	if _v_lines.size() >= 5 and _h_lines.size() >= 5:
		var col := -1
		var row := -1
		for i in range(4):
			var u0 := float((_v_lines[i] as Dictionary).get("u", 0.0))
			var u1 := float((_v_lines[i + 1] as Dictionary).get("u", 1.0))
			if u >= minf(u0, u1) and u <= maxf(u0, u1):
				col = i
				break
		for j in range(4):
			var v0 := float((_h_lines[j] as Dictionary).get("v", 0.0))
			var v1 := float((_h_lines[j + 1] as Dictionary).get("v", 1.0))
			if v >= minf(v0, v1) and v <= maxf(v0, v1):
				row = j
				break
		if col >= 0 and row >= 0:
			return Vector2i(col, row)
	var gx := int(floor((u - BOARD_MARGIN) / BOARD_USABLE * float(MangqiStackBoard.WIDTH)))
	var gy := int(floor((v - BOARD_MARGIN) / BOARD_USABLE * float(MangqiStackBoard.HEIGHT)))
	if gx < 0 or gy < 0 or gx >= MangqiStackBoard.WIDTH or gy >= MangqiStackBoard.HEIGHT:
		return Vector2i(-1, -1)
	return Vector2i(gx, gy)


## Vertical cylinder around piece center (XZ circle + Y slab). Returns ray t or -1.
func _ray_hit_piece_cylinder(origin: Vector3, dir: Vector3, center: Vector3) -> float:
	var radius := PIECE_R * 1.05
	var half_h := PIECE_H * 0.55
	var o := Vector2(origin.x - center.x, origin.z - center.z)
	var d := Vector2(dir.x, dir.z)
	var a := d.dot(d)
	var best := -1.0
	if a > 1.0e-10:
		var b := 2.0 * o.dot(d)
		var c := o.dot(o) - radius * radius
		var disc := b * b - 4.0 * a * c
		if disc >= 0.0:
			var sd := sqrt(disc)
			for t_cand in [(-b - sd) / (2.0 * a), (-b + sd) / (2.0 * a)]:
				if t_cand < 0.0:
					continue
				var py: float = origin.y + dir.y * t_cand
				if py >= center.y - half_h and py <= center.y + half_h:
					if best < 0.0 or t_cand < best:
						best = t_cand
	# Top cap disc (easier click on face)
	if absf(dir.y) > 1.0e-6:
		var cap_y := center.y + PIECE_H * 0.5 + 0.012
		var t_cap := (cap_y - origin.y) / dir.y
		if t_cap >= 0.0:
			var hx := origin.x + dir.x * t_cap - center.x
			var hz := origin.z + dir.z * t_cap - center.z
			if hx * hx + hz * hz <= radius * radius:
				if best < 0.0 or t_cap < best:
					best = t_cap
	return best

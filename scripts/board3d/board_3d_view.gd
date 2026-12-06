## 3D board + wood cylinder pieces inside a SubViewport. Orbit camera; cell picks via raycast.
class_name MangqiBoard3DView
extends SubViewportContainer

signal cell_clicked(x: int, y: int)

const CELL := 1.05
const PIECE_R := 0.38
const PIECE_H := 0.22
const BOARD_Y := 0.0

## Board color presets
const BOARD_WHITE := Color("#FFFFFF")
const BOARD_LIGHT_WOOD := Color("#E0C9A0")
const BOARD_CREAM := Color("#FFF5E0")

## Wood piece faces (warm); red/black via glyph + rim
const WOOD_FACE := Color("#C9A66B")
const WOOD_FACE_LT := Color("#D8B87A")
const DARK_FACE := Color("#5C4B32")
const RED_GLYPH := Color("#A31E25")
const BLACK_GLYPH := Color("#151B2B")
const DARK_GLYPH := Color("#F4DDA4")
const RED_RIM := Color("#D95757")
const BLACK_RIM := Color("#4A5568")
const DARK_RIM := Color("#D1AD63")
const SELECT_EMISSIVE := Color(1.0, 0.85, 0.2)

var board_color: Color = BOARD_WHITE
var _vp: SubViewport
var _world: Node3D
var _cam: Camera3D
var _board_mesh: MeshInstance3D
var _board_mat: StandardMaterial3D
var _pieces: Dictionary = {}  # Vector2i -> Node3D
var _cell_bodies: Dictionary = {}  # Vector2i -> StaticBody3D
var _selected: Vector2i = Vector2i(-1, -1)
var _orbit_yaw: float = 0.35
var _orbit_pitch: float = 1.05
var _orbit_dist: float = 8.2
var _orbit_target: Vector3 = Vector3((MangqiBoard.WIDTH - 1) * CELL * 0.5, 0.0, (MangqiBoard.HEIGHT - 1) * CELL * 0.5)
var _dragging: bool = false
var _drag_button: int = -1
var _last_mouse: Vector2 = Vector2.ZERO
var _light: DirectionalLight3D

func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_viewport()
	_rebuild_cells()
	_update_camera()

func set_board_color(c: Color) -> void:
	board_color = c
	if _board_mat != null:
		_board_mat.albedo_color = c

func set_selected(cell: Vector2i) -> void:
	_selected = cell
	# Refresh emissive on pieces handled by sync_from_board caller

func _build_viewport() -> void:
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.transparent_bg = false
	_vp.handle_input_locally = false
	_vp.physics_object_picking = false
	add_child(_vp)

	_world = Node3D.new()
	_world.name = "BoardWorld"
	_vp.add_child(_world)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#1A1F2A")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.52, 0.48)
	e.ambient_light_energy = 0.55
	env.environment = e
	_world.add_child(env)

	_light = DirectionalLight3D.new()
	_light.light_energy = 1.15
	_light.shadow_enabled = false
	_light.rotation_degrees = Vector3(-50, 35, 0)
	_world.add_child(_light)

	_cam = Camera3D.new()
	_cam.current = true
	_cam.fov = 38.0
	_world.add_child(_cam)

	# Board slab
	_board_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(MangqiBoard.WIDTH * CELL + 0.35, 0.18, MangqiBoard.HEIGHT * CELL + 0.35)
	_board_mesh.mesh = box
	_board_mat = StandardMaterial3D.new()
	_board_mat.albedo_color = board_color
	_board_mat.roughness = 0.72
	_board_mat.metallic = 0.05
	_board_mesh.material_override = _board_mat
	_board_mesh.position = Vector3(
		(MangqiBoard.WIDTH - 1) * CELL * 0.5,
		BOARD_Y - 0.09,
		(MangqiBoard.HEIGHT - 1) * CELL * 0.5
	)
	_world.add_child(_board_mesh)

	# Grid lines (thin boxes)
	_add_grid_lines()

func _add_grid_lines() -> void:
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.55, 0.5, 0.42, 0.85)
	line_mat.roughness = 1.0
	for x in range(MangqiBoard.WIDTH + 1):
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.03, 0.02, MangqiBoard.HEIGHT * CELL)
		m.mesh = b
		m.material_override = line_mat
		m.position = Vector3(
			(x - 0.5) * CELL,
			BOARD_Y + 0.01,
			(MangqiBoard.HEIGHT - 1) * CELL * 0.5
		)
		_world.add_child(m)
	for y in range(MangqiBoard.HEIGHT + 1):
		var m2 := MeshInstance3D.new()
		var b2 := BoxMesh.new()
		b2.size = Vector3(MangqiBoard.WIDTH * CELL, 0.02, 0.03)
		m2.mesh = b2
		m2.material_override = line_mat
		m2.position = Vector3(
			(MangqiBoard.WIDTH - 1) * CELL * 0.5,
			BOARD_Y + 0.01,
			(y - 0.5) * CELL
		)
		_world.add_child(m2)

func _rebuild_cells() -> void:
	for k in _cell_bodies.keys():
		var n: Node = _cell_bodies[k]
		if is_instance_valid(n):
			n.queue_free()
	_cell_bodies.clear()
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var body := StaticBody3D.new()
			body.position = _cell_pos(x, y)
			body.collision_layer = 1
			body.collision_mask = 0
			var col := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(CELL * 0.92, 0.35, CELL * 0.92)
			col.shape = shape
			col.position = Vector3(0, 0.1, 0)
			body.add_child(col)
			body.set_meta("cell", Vector2i(x, y))
			_world.add_child(body)
			_cell_bodies[Vector2i(x, y)] = body

func _cell_pos(x: int, y: int) -> Vector3:
	return Vector3(float(x) * CELL, BOARD_Y, float(y) * CELL)

func sync_from_board(board: MangqiBoard, selected: Vector2i = Vector2i(-1, -1)) -> void:
	_selected = selected
	var live: Dictionary = {}
	for y in MangqiBoard.HEIGHT:
		for x in MangqiBoard.WIDTH:
			var p: MangqiPiece = board.get_piece(x, y)
			var key := Vector2i(x, y)
			if p == null:
				if _pieces.has(key):
					(_pieces[key] as Node).queue_free()
					_pieces.erase(key)
				continue
			live[key] = true
			var node: Node3D
			if _pieces.has(key):
				node = _pieces[key]
			else:
				node = _make_piece_node()
				_world.add_child(node)
				_pieces[key] = node
			_style_piece(node, p, key == selected)
			node.position = _cell_pos(x, y) + Vector3(0, PIECE_H * 0.5 + 0.02, 0)
	# Remove stale
	var to_del: Array = []
	for k in _pieces.keys():
		if not live.has(k):
			to_del.append(k)
	for k2 in to_del:
		(_pieces[k2] as Node).queue_free()
		_pieces.erase(k2)

func _make_piece_node() -> Node3D:
	var root := Node3D.new()
	var cyl := MeshInstance3D.new()
	cyl.name = "Disc"
	var mesh := CylinderMesh.new()
	mesh.top_radius = PIECE_R
	mesh.bottom_radius = PIECE_R
	mesh.height = PIECE_H
	mesh.radial_segments = 32
	cyl.mesh = mesh
	root.add_child(cyl)

	# Flat wood top cap so face reads clearly as warm wood (not washed white)
	var cap := MeshInstance3D.new()
	cap.name = "Cap"
	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = PIECE_R * 0.96
	cap_mesh.bottom_radius = PIECE_R * 0.96
	cap_mesh.height = 0.02
	cap_mesh.radial_segments = 32
	cap.mesh = cap_mesh
	cap.position = Vector3(0, PIECE_H * 0.5 + 0.01, 0)
	root.add_child(cap)

	var rim := MeshInstance3D.new()
	rim.name = "Rim"
	var ring := CylinderMesh.new()
	ring.top_radius = PIECE_R * 1.05
	ring.bottom_radius = PIECE_R * 1.05
	ring.height = 0.04
	ring.radial_segments = 32
	rim.mesh = ring
	rim.position = Vector3(0, PIECE_H * 0.42, 0)
	root.add_child(rim)

	var label := Label3D.new()
	label.name = "Glyph"
	label.font_size = 42
	label.pixel_size = 0.009
	label.outline_size = 10
	label.position = Vector3(0, PIECE_H * 0.5 + 0.04, 0)
	label.rotation_degrees = Vector3(-90, 0, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	root.add_child(label)
	return root

func _style_piece(node: Node3D, p: MangqiPiece, selected: bool) -> void:
	var disc: MeshInstance3D = node.get_node("Disc")
	var cap: MeshInstance3D = node.get_node("Cap")
	var rim: MeshInstance3D = node.get_node("Rim")
	var glyph: Label3D = node.get_node("Glyph")
	var face_mat := StandardMaterial3D.new()
	face_mat.roughness = 0.62
	face_mat.metallic = 0.05
	var cap_mat := StandardMaterial3D.new()
	cap_mat.roughness = 0.58
	cap_mat.metallic = 0.04
	var rim_mat := StandardMaterial3D.new()
	rim_mat.roughness = 0.35
	rim_mat.metallic = 0.2
	if not p.is_revealed:
		# Blank/patterned wood disc only — no 「暗」 glyph.
		face_mat.albedo_color = DARK_FACE
		cap_mat.albedo_color = DARK_FACE.lightened(0.05)
		rim_mat.albedo_color = DARK_RIM
		glyph.text = ""
		glyph.modulate = DARK_GLYPH
		glyph.outline_modulate = Color(0.15, 0.1, 0.05)
	else:
		var wood := WOOD_FACE_LT if p.color == MangqiPiece.ColorSide.RED else WOOD_FACE
		face_mat.albedo_color = wood.darkened(0.08)
		cap_mat.albedo_color = wood
		glyph.text = p.display_name()
		if p.color == MangqiPiece.ColorSide.RED:
			rim_mat.albedo_color = RED_RIM
			glyph.modulate = RED_GLYPH
			glyph.outline_modulate = Color(1, 0.92, 0.85)
		else:
			rim_mat.albedo_color = BLACK_RIM
			glyph.modulate = BLACK_GLYPH
			glyph.outline_modulate = Color(0.95, 0.95, 0.95)
	if selected:
		cap_mat.emission_enabled = true
		cap_mat.emission = SELECT_EMISSIVE
		cap_mat.emission_energy_multiplier = 0.65
	disc.material_override = face_mat
	cap.material_override = cap_mat
	rim.material_override = rim_mat

func _update_camera() -> void:
	if _cam == null:
		return
	var cp := clampf(_orbit_pitch, 0.25, 1.35)
	_orbit_pitch = cp
	var offset := Vector3(
		sin(_orbit_yaw) * cos(cp),
		sin(cp),
		cos(_orbit_yaw) * cos(cp)
	) * _orbit_dist
	_cam.position = _orbit_target + offset
	_cam.look_at(_orbit_target, Vector3.UP)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_orbit_dist = clampf(_orbit_dist - 0.4, 5.0, 16.0)
			_update_camera()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_orbit_dist = clampf(_orbit_dist + 0.4, 5.0, 16.0)
			_update_camera()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			if mb.pressed:
				_dragging = true
				_drag_button = mb.button_index
				_last_mouse = mb.position
				accept_event()
			elif _drag_button == mb.button_index:
				_dragging = false
				_drag_button = -1
				accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_try_pick(mb.position)
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		var d: Vector2 = mm.position - _last_mouse
		_last_mouse = mm.position
		_orbit_yaw -= d.x * 0.008
		_orbit_pitch += d.y * 0.008
		_update_camera()
		accept_event()

func _try_pick(local_pos: Vector2) -> void:
	if _cam == null or _vp == null:
		return
	var from := _cam.project_ray_origin(local_pos)
	var dir := _cam.project_ray_normal(local_pos)
	var space := _vp.world_3d.direct_space_state
	if space == null:
		return
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 80.0)
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return
	var collider = hit.get("collider")
	if collider == null or not collider.has_meta("cell"):
		return
	var cell: Vector2i = collider.get_meta("cell")
	cell_clicked.emit(cell.x, cell.y)

func reset_camera() -> void:
	_orbit_yaw = 0.35
	_orbit_pitch = 1.05
	_orbit_dist = 8.2
	_update_camera()

func notify_viewport_size(_sz: Vector2) -> void:
	# stretch=true: SubViewportContainer owns size; no-op
	pass

class_name AssetGallery
extends Node3D
## Interactive viewer for all 86 GLBs with focus mode on the 10 M3 preview models.
## Supports WASD/RMB/Q/E/Shift and full gamepad parity (LS move, RS look, LB/RB height, RT fast).
##
## Tree: AssetGallery (asset_gallery.tscn)
##       |- WorldEnvironment, Sun, Floor, Camera3D, InviteExit
##       |- 86 GLB instances
##       '- Hud (CanvasLayer, created here) > Panel > Title, Hint, FocusM3, Overview, Back

const ONLINE_PATH: String = "res://scenes/main/online_world.tscn"
const MENU_PATH: String = "res://scenes/main/main_menu.tscn"
const MOVE_SPEED: float = 14.0
const FAST_MULT: float = 2.8
const MOUSE_SENS: float = 0.004
const PAD_LOOK_SPEED: float = 2.2
const PITCH_LIMIT: float = deg_to_rad(82.0)

const M3_PREVIEW_MODELS: Array[StringName] = [
	&"enemy_inspector",
	&"enemy_mannequin",
	&"enemy_pigeon",
	&"enemy_rift_shadow",
	&"trap_conveyor",
	&"trap_industrial_fan",
	&"trap_spring_mine",
	&"puzzle_launch_seesaw",
	&"puzzle_weight_plate_door",
	&"crossing_floating_debris",
]

var _yaw: float = 0.0
var _pitch: float = -0.52
var _dragging: bool = false
var _home_transform: Transform3D
var _m3_markers: Array[Label3D] = []
var _status_label: Label = null

@onready var _camera: Camera3D = $Camera3D
@onready var _net: Node = get_node_or_null(^"/root/NetworkManager")


func _ready() -> void:
	_home_transform = _camera.transform
	_sync_angles_from_camera()
	_show_loot_whole()
	_build_hud()


func _input(event: InputEvent) -> void:
	InputGlyphs.live.observe(event)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		go_back()
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_RIGHT:
		_dragging = mb.pressed
		return
	var mm: InputEventMouseMotion = event as InputEventMouseMotion
	if mm != null and _dragging:
		_apply_look(-mm.relative.x * MOUSE_SENS, -mm.relative.y * MOUSE_SENS)


func _process(delta: float) -> void:
	var look: Vector2 = Input.get_vector(&"camera_left", &"camera_right", &"camera_up", &"camera_down")
	if look.length_squared() > 0.0001:
		_apply_look(-look.x * PAD_LOOK_SPEED * delta, -look.y * PAD_LOOK_SPEED * delta)
	var move: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var lift: float = 0.0
	if Input.is_action_pressed(&"grab_interact") or Input.is_action_pressed(&"spell_cycle_next"):
		lift += 1.0
	if Input.is_action_pressed(&"spell_cycle_prev"):
		lift -= 1.0
	var fast: bool = Input.is_action_pressed(&"sprint") or Input.is_action_pressed(&"broom_thrust")
	var speed: float = MOVE_SPEED * (FAST_MULT if fast else 1.0)
	var forward: Vector3 = -_camera.global_basis.z
	var right: Vector3 = _camera.global_basis.x
	var step: Vector3 = (forward * -move.y + right * move.x + Vector3.UP * lift) * speed * delta
	_camera.global_position += step


## The three looks of a piece of loot (LootWear) are in the same place.
func _show_loot_whole() -> void:
	for look: String in [LootWear.NAMES[LootWear.Look.WORN], LootWear.NAMES[LootWear.Look.SCRAP]]:
		for part: Node in find_children("*" + look, "MeshInstance3D"):
			(part as MeshInstance3D).hide()


func focus_m3_preview() -> void:
	var found: Array[Node3D] = _find_m3_nodes()
	if found.is_empty():
		return
	var center: Vector3 = Vector3.ZERO
	for node: Node3D in found:
		center += node.global_position
	center /= float(found.size())
	_camera.global_position = center + Vector3(0.0, 20.0, 34.0)
	_camera.look_at(center + Vector3(0.0, 1.0, 0.0), Vector3.UP)
	_sync_angles_from_camera()
	_show_m3_markers(found)
	if _status_label != null:
		_status_label.text = tr("Foco M3: %d/%d modelos destacados") % [found.size(), M3_PREVIEW_MODELS.size()]


func reset_overview() -> void:
	_camera.transform = _home_transform
	_sync_angles_from_camera()
	_clear_m3_markers()
	if _status_label != null:
		_status_label.text = "Vista geral: 86 modelos"


func get_m3_models_found() -> Array[StringName]:
	var names: Array[StringName] = []
	for mod_name: StringName in M3_PREVIEW_MODELS:
		if get_node_or_null(NodePath(mod_name)) != null:
			names.append(mod_name)
	return names


func get_return_scene_path() -> String:
	return ONLINE_PATH if IslandLayout.is_local_training(_net) else MENU_PATH


func go_back() -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file(get_return_scene_path())


func _find_m3_nodes() -> Array[Node3D]:
	var nodes: Array[Node3D] = []
	for mod_name: StringName in M3_PREVIEW_MODELS:
		var node: Node3D = get_node_or_null(NodePath(mod_name)) as Node3D
		if node != null:
			nodes.append(node)
	return nodes


func _show_m3_markers(nodes: Array[Node3D]) -> void:
	_clear_m3_markers()
	for node: Node3D in nodes:
		var tag: Label3D = Label3D.new()
		tag.text = "M3\n" + String(node.name)
		tag.font_size = 44
		tag.outline_size = 10
		tag.pixel_size = 0.008
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.modulate = Color(1.0, 0.88, 0.36, 1.0)
		tag.position = Vector3(0.0, 2.8, 0.0)
		tag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(tag)
		_m3_markers.append(tag)


func _clear_m3_markers() -> void:
	for tag: Label3D in _m3_markers:
		if is_instance_valid(tag):
			tag.queue_free()
	_m3_markers.clear()


func _apply_look(dyaw: float, dpitch: float) -> void:
	_yaw += dyaw
	_pitch = clampf(_pitch + dpitch, -PITCH_LIMIT, PITCH_LIMIT)
	_camera.rotation = Vector3(_pitch, _yaw, 0.0)


func _sync_angles_from_camera() -> void:
	_pitch = clampf(_camera.rotation.x, -PITCH_LIMIT, PITCH_LIMIT)
	_yaw = _camera.rotation.y


func _build_hud() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = &"GalleryHud"
	var panel: PanelContainer = PanelContainer.new()
	panel.position = Vector2(18.0, 18.0)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 6)
	var title: Label = Label.new()
	title.text = "Galeria de Assets — 86 modelos (10 preview M3)"
	var hint: Label = Label.new()
	_status_label = Label.new()
	_status_label.text = "Vista geral: 86 modelos"
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	var focus_btn: Button = Button.new()
	focus_btn.name = &"FocusM3Button"
	focus_btn.text = "Focar Preview M3 (10 modelos)"
	focus_btn.pressed.connect(focus_m3_preview)
	var home_btn: Button = Button.new()
	home_btn.name = &"OverviewButton"
	home_btn.text = "Vista Geral"
	home_btn.pressed.connect(reset_overview)
	var back_btn: Button = Button.new()
	back_btn.name = &"BackButton"
	InputGlyphs.live.changed.connect(_write.bind(hint, back_btn))
	_write(hint, back_btn)
	back_btn.pressed.connect(go_back)
	row.add_child(focus_btn)
	row.add_child(home_btn)
	row.add_child(back_btn)
	box.add_child(title)
	box.add_child(hint)
	box.add_child(_status_label)
	box.add_child(row)
	panel.add_child(box)
	layer.add_child(panel)
	add_child(layer)
	focus_btn.grab_focus()


func _write(hint: Label, back: Button) -> void:
	var moves: String = "{move_forward}{move_left}{move_back}{move_right} mover · Clique direito e arraste para girar"
	if InputGlyphs.live.on_pad():
		moves = "{move_left}/{move_forward} mover · {camera_left}/{camera_up} girar"
	hint.text = InputGlyphs.live.text(tr(moves) + tr(" · {spell_cycle_prev}/{spell_cycle_next} altura · {broom_thrust} rápido"))
	back.text = InputGlyphs.live.text(tr("Voltar ao treino ({ui_cancel})"))

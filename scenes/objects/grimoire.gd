class_name Grimoire
extends SharedCrate
## The group's spellbook (GDD 3.3 and 3.4, CONTRACTS 4.4 and 7.8). Inherits SharedCrate
## so CrateSync moves it between hands, the broom's basket and the winch with zero extra
## network code. Holds transcribed spells, opens diegetically while read, and floats with
## a beacon for 60 s when dropped into the abyss.
##
## Tree: Grimoire (RigidBody3D, layers grabbable_loot + winch_target, groups grabbable + grimoire)
##       |- CollisionShape3D, HookPoint (Marker3D)
##       |- Visual (Node3D) > ClosedMesh, OpenMesh, PagesLabel (Label3D), AuraGlow
##       '- FloatBeacon (Node3D) > BalloonMesh, LightBeam, TimerLabel (Label3D)

enum FloatState { NORMAL, FLOATING, LOST }

signal entries_changed()
signal float_state_changed(state: FloatState, seconds_left: float)

const FLOAT_DURATION_S: float = 60.0
const FLOAT_SURFACE_Y: float = -1.5

var entries: Array[SpellData] = []
var charges: PackedInt32Array = []
var float_state: FloatState = FloatState.NORMAL
var float_left_s: float = FLOAT_DURATION_S
var _is_open: bool = false

@onready var _closed_mesh: Node3D = $Visual/ClosedMesh
@onready var _open_mesh: Node3D = $Visual/OpenMesh
@onready var _pages_label: Label3D = $Visual/PagesLabel
@onready var _aura_glow: Node3D = $Visual/AuraGlow
@onready var _beacon: Node3D = $FloatBeacon
@onready var _timer_label: Label3D = $FloatBeacon/TimerLabel


func _ready() -> void:
	if not is_in_group(&"grimoire"):
		add_to_group(&"grimoire")
	_apply_open_visual()
	_apply_float_visual()


func is_open() -> bool:
	return _is_open


func set_open(opened: bool) -> void:
	if _is_open == opened:
		return
	_is_open = opened
	_apply_open_visual()


func add_entry(spell: SpellData, add_charge: int = 1) -> void:
	if spell == null:
		return
	entries.append(spell)
	charges.append(maxi(add_charge, 0))
	refresh_pages_text()
	entries_changed.emit()


func set_book(new_entries: Array[SpellData], new_charges: PackedInt32Array) -> void:
	entries = new_entries.duplicate()
	charges = new_charges.duplicate()
	while charges.size() < entries.size():
		charges.append(1)
	refresh_pages_text()
	entries_changed.emit()


func clear_book() -> void:
	entries.clear()
	charges.clear()
	refresh_pages_text()
	entries_changed.emit()


func get_spell_ids() -> PackedStringArray:
	var ids: PackedStringArray = []
	for spell: SpellData in entries:
		ids.append(String(spell.id))
	return ids


func reset_to(home: Vector3) -> void:
	clear_book()
	set_float_state(FloatState.NORMAL, FLOAT_DURATION_S)
	global_position = home
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	freeze = false
	teleports = (teleports + 1) % 256


static func load_spells(spell_ids: PackedStringArray) -> Array[SpellData]:
	var loaded: Array[SpellData] = []
	for id_str: String in spell_ids:
		var path: String = "res://data/spells/%s.tres" % id_str
		if ResourceLoader.exists(path):
			var data: SpellData = load(path) as SpellData
			if data != null:
				loaded.append(data)
	return loaded


func set_float_state(state: FloatState, left_s: float) -> void:
	float_state = state
	float_left_s = clampf(left_s, 0.0, FLOAT_DURATION_S)
	_apply_float_visual()
	float_state_changed.emit(float_state, float_left_s)


func refresh_pages_text(synergy: float = 1.0, value: int = -1) -> void:
	if _pages_label == null:
		return
	var lines: PackedStringArray = ["GRIMORIO (%d pag.)" % entries.size()]
	for index: int in entries.size():
		var spell: SpellData = entries[index]
		var left: int = charges[index] if index < charges.size() else 0
		lines.append("%d. %s [%d]" % [index + 1, spell.display_name, left])
	if entries.is_empty():
		lines.append("(vazio)")
	if value >= 0:
		lines.append("Sinergia %.2fx | %d moedas" % [synergy, value])
	_pages_label.text = "\n".join(lines)


func _apply_open_visual() -> void:
	if _closed_mesh != null:
		_closed_mesh.visible = not _is_open
	if _open_mesh != null:
		_open_mesh.visible = _is_open
	if _pages_label != null:
		_pages_label.visible = _is_open
	if _aura_glow != null:
		_aura_glow.visible = float_state != FloatState.LOST


func _apply_float_visual() -> void:
	var is_lost: bool = float_state == FloatState.LOST
	var is_floating: bool = float_state == FloatState.FLOATING
	visible = not is_lost
	if _aura_glow != null:
		_aura_glow.visible = not is_lost
	if _beacon != null:
		_beacon.visible = is_floating
	if _timer_label != null and is_floating:
		_timer_label.text = "%ds" % ceili(float_left_s)
	if is_lost:
		collision_layer = 0
		freeze = true
	elif is_floating:
		collision_layer = 264
		set_collision_layer_value(WinchAim.TARGET_LAYER, true)
	elif collision_layer == 0:
		collision_layer = 264

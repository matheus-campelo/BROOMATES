class_name DiegeticReader
extends Node
## Diegetic reading of the Grimoire and GuildContract over the shoulder (M2.4, GDD 3.6).
## Never pauses the game and never opens a fullscreen menu. Holding inspect_grimoire
## (only while carrying a Grimoire) or inspect_contract (always on foot) zooms the
## ThirdPersonCamera and switches InputGate to State.INSPECTING. Also forwards altar
## hold-to-transcribe intent to GrimoireSync.
##
## Tree: WizardPlayer > DiegeticReader (Node)

signal reading_changed(mode: ReadMode)
signal transcribe_intent(altar: SpellAltar, active: bool)

enum ReadMode { NONE, GRIMOIRE, CONTRACT }

const CONTRACT_SCENE: PackedScene = preload("res://scenes/objects/guild_contract.tscn")
const CONTRACT_OFFSET: Vector3 = Vector3(0.42, -0.08, -0.82)
const ALTAR_REACH_M: float = 2.8

var _mode: ReadMode = ReadMode.NONE
var _contract: GuildContract = null
var _opened_book: Grimoire = null
var _active_altar: SpellAltar = null
var _contract_data: Dictionary = {
	&"cycle": 1, &"night": 1, &"phase": GameManagerNode.PREPARATION,
	&"balance": 0, &"quota": 0, &"paid": 0, &"fee": 0,
}

@onready var _wizard: WizardPlayer = get_parent() as WizardPlayer
@onready var _input: PlayerInput = $"../PlayerInput"
@onready var _hands: CarryHands = $"../HandsController"
@onready var _camera_rig: ThirdPersonCamera = $"../CameraRig"


func _ready() -> void:
	process_physics_priority = -2
	_contract = CONTRACT_SCENE.instantiate() as GuildContract
	_contract.visible = false
	var cam: Camera3D = _camera_rig.get_node_or_null(^"SpringArm3D/Camera3D") as Camera3D
	if cam != null:
		cam.add_child(_contract)
		_contract.position = CONTRACT_OFFSET
		_contract.rotation = Vector3(-0.08, 0.2, 0.0)
	else:
		_wizard.add_child(_contract)
	_apply_contract_text()


func _exit_tree() -> void:
	_close_book()
	if _active_altar != null:
		transcribe_intent.emit(_active_altar, false)
		_active_altar = null


func get_mode() -> ReadMode:
	return _mode


func get_contract() -> GuildContract:
	return _contract


func get_contract_data() -> Dictionary:
	return _contract_data


func can_start_transcribe() -> bool:
	return (_mode == ReadMode.NONE and not _wizard.is_tumbled()
			and not _wizard.is_seated() and _held_grimoire() != null
			and _candidate_altar() != null)


func apply_contract_snapshot(cycle: int, night: int, phase: StringName, balance: int,
		quota: int, paid: int, fee: int) -> void:
	_contract_data = {
		&"cycle": cycle, &"night": night, &"phase": phase,
		&"balance": balance, &"quota": quota, &"paid": paid, &"fee": fee,
	}
	_apply_contract_text()


func _physics_process(_delta: float) -> void:
	if _wizard == null or _input == null or not _wizard.owns_presentation:
		return
	_update_reading()
	_update_transcribe_intent()


func _update_reading() -> void:
	var can_read: bool = not _wizard.is_tumbled() and not _wizard.is_seated()
	var held_book: Grimoire = _held_grimoire()
	var next_mode: ReadMode = ReadMode.NONE
	if can_read and _input.inspect_grimoire_held and held_book != null:
		next_mode = ReadMode.GRIMOIRE
	elif can_read and _input.inspect_contract_held:
		next_mode = ReadMode.CONTRACT
	if next_mode != _mode:
		_set_mode(next_mode, held_book)
	elif _mode == ReadMode.GRIMOIRE and held_book != _opened_book:
		_set_mode(ReadMode.NONE, null)


func _set_mode(next_mode: ReadMode, held_book: Grimoire) -> void:
	_close_book()
	_mode = next_mode
	var is_reading: bool = _mode != ReadMode.NONE
	_wizard.set_meta(&"inspecting", is_reading)
	_camera_rig.set_inspect_zoom(is_reading)
	_contract.visible = _mode == ReadMode.CONTRACT
	if _mode == ReadMode.GRIMOIRE and held_book != null:
		_opened_book = held_book
		_opened_book.set_open(true)
	if not _wizard.is_tumbled() and not _wizard.is_seated():
		_input.gate.enter(InputGate.State.INSPECTING if is_reading else InputGate.State.ON_FOOT)
	reading_changed.emit(_mode)


func _close_book() -> void:
	if _opened_book != null and is_instance_valid(_opened_book):
		_opened_book.set_open(false)
	_opened_book = null


func _held_grimoire() -> Grimoire:
	return _hands.get_held_body() as Grimoire


func _update_transcribe_intent() -> void:
	var altar: SpellAltar = _candidate_altar()
	var wants: bool = (altar != null and _input.interact_held
			and _mode == ReadMode.NONE and not _wizard.is_tumbled()
			and not _wizard.is_seated() and _held_grimoire() != null)
	if wants and altar != _active_altar:
		if _active_altar != null:
			transcribe_intent.emit(_active_altar, false)
		_active_altar = altar
		transcribe_intent.emit(_active_altar, true)
	elif not wants and _active_altar != null:
		transcribe_intent.emit(_active_altar, false)
		_active_altar = null


func _candidate_altar() -> SpellAltar:
	var closest: SpellAltar = null
	var best_d: float = ALTAR_REACH_M
	for node: Node in get_tree().get_nodes_in_group(&"spell_altars"):
		var altar: SpellAltar = node as SpellAltar
		if altar == null or altar.spent:
			continue
		var d: float = altar.global_position.distance_to(_wizard.global_position)
		if d <= best_d:
			best_d = d
			closest = altar
	return closest


func _apply_contract_text() -> void:
	if _contract == null:
		return
	_contract.update_text(
		int(_contract_data[&"cycle"]),
		int(_contract_data[&"night"]),
		_contract_data[&"phase"] as StringName,
		int(_contract_data[&"balance"]),
		int(_contract_data[&"quota"]),
		int(_contract_data[&"paid"]),
		int(_contract_data[&"fee"]),
	)

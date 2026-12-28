class_name SyncProbe
extends Node
## Sits in each game process of player_sync_check: presses real keys there and
## tells the host, every physics tick, what that game shows.

const ONLINE_PATH: String = "res://scenes/main/online_world.tscn"
const SAME_PLACE_M: float = 0.03

## On the host: the newest report of every game, by peer id. A report has the
## wizards that game shows, by slot, how many it saw being put back and how many pants it played.
var reports: Dictionary[int, Dictionary] = {}
## Where this game showed every wizard, one Dictionary by slot per tick.
var track: Array[Dictionary] = []

var _jumps: Dictionary[int, int] = {}
var _airborne: Dictionary[int, bool] = {}
var _returns: int = 0
var _pants: int = 0
var _abyss: int = 0
var _arena: GreyboxArena = null

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")


func _ready() -> void:
	process_physics_priority = 100  # after everything that moves a wizard
	get_node(^"/root/AudioManager").connect(&"sfx_played", func(id: StringName) -> void:
		_pants += int(id == &"pant")
		_abyss += int(id == &"abyss_return"))


func _physics_process(_delta: float) -> void:
	var world: Node = get_tree().current_scene
	if world == null or world.scene_file_path != ONLINE_PATH or _net.slot_of(_me()) < 0:
		return
	if _arena == null:
		_arena = world.get_node(^"GreyboxArena") as GreyboxArena
		# Each game also returns the lost hats that fall into its own pit.
		_arena.body_placed.connect(func(body: Node3D, _at: Vector3, _why: BodySnapshot.Move) -> void:
			_returns += int(body is CharacterBody3D))
	tell.rpc_id(NetworkManagerNode.HOST_ID, _observe())


## What this game shows right now.
func _observe() -> Dictionary:
	track.append(_wizards())
	return {"wizards": track[-1], "returns": _returns, "pants": _pants,
			"abyss": _abyss}


func crew() -> WizardCrew:
	return get_tree().current_scene.get_node(^"WizardCrew") as WizardCrew


func wizard() -> WizardPlayer:
	return get_tree().current_scene.get_node(^"WizardPlayer") as WizardPlayer


## Milliseconds between the stamps of consecutive physics ticks in this game.
func stamp_steps_ms(ticks: int) -> Array[float]:
	var steps: Array[float] = []
	await get_tree().physics_frame
	var last: float = crew().get_clock()
	while steps.size() < ticks:
		await get_tree().physics_frame
		steps.append((crew().get_clock() - last) * 1000.0)
		last = crew().get_clock()
	return steps


@rpc("any_peer", "call_local", "reliable")
func tell(report: Dictionary) -> void:
	reports[multiplayer.get_remote_sender_id()] = report


@rpc("authority", "call_local", "reliable")
func press(key: Key, down: bool) -> void:
	RoomCheck.press_key(key, down)


## A slow computer: several physics ticks in each drawn frame.
@rpc("authority", "call_local", "reliable")
func set_max_fps(fps: int) -> void:
	Engine.max_fps = fps


@rpc("authority", "call_local", "reliable")
func tumble() -> void:
	wizard().trigger_tumble(Vector3(0.0, 3.0, 1.0), 1.2, true)


## What Godot does when the player closes the window.
@rpc("authority", "call_remote", "reliable")
func close_game() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	get_tree().root.close_requested.emit()


## Dies without a goodbye, as in a crash.
@rpc("authority", "call_remote", "reliable")
func crash_game() -> void:
	OS.kill(OS.get_process_id())


## Walks forward for a second and tells how far this game showed `other` and its
## own wizard go in the last half of it.
@rpc("authority", "call_remote", "reliable")
func walk_alone(other: int) -> void:
	press(KEY_W, true)
	track.clear()
	while track.size() < 60:
		await get_tree().physics_frame
	press(KEY_W, false)
	var mine: int = _net.slot_of(_me())
	told_alone.rpc_id(NetworkManagerNode.HOST_ID, _moved(mine, 0, 2), _moved(mine, 30, 59),
			_moved(other, 30, 59))


## first_ticks, own_wizard and other_wizard are metres.
signal walked_alone(first_ticks: float, own_wizard: float, other_wizard: float)


@rpc("any_peer", "call_remote", "reliable")
func told_alone(first_ticks: float, own_wizard: float, other_wizard: float) -> void:
	walked_alone.emit(first_ticks, own_wizard, other_wizard)


## Everything a changed game could send to move somebody.
@rpc("authority", "call_remote", "reliable")
func cheat(victim: int) -> void:
	var far: BodySnapshot = RemoteWizard.snapshot_of(wizard())
	far.time = Time.get_ticks_msec() / 1000.0 + 1.0
	far.position = Vector3(0.0, 5.0, -15.0)
	var broken: PackedByteArray = far.to_bytes()
	broken.encode_float(4, NAN)
	crew().request_move.rpc_id(NetworkManagerNode.HOST_ID, broken)
	crew().request_move.rpc_id(NetworkManagerNode.HOST_ID, PackedByteArray([1, 2, 3]))
	crew().request_move.rpc_id(victim, far.to_bytes())
	var forged: Dictionary[int, PackedByteArray] = {victim: far.to_bytes(), 1: far.to_bytes()}
	crew().share_moves.rpc(forged)
	crew().place_wizard.rpc(9, far.position, BodySnapshot.Move.CORRECTED)


## Tells the host this wizard is somewhere it did not walk to.
@rpc("authority", "call_remote", "reliable")
func claim(position: Vector3) -> void:
	_claim(position, 0, 1)


## Each refusal raises the host's count of returns, which a changed game can guess.
@rpc("authority", "call_remote", "reliable")
func jump_after_refusals(jumps: int, metres: float) -> void:
	var start: Vector3 = wizard().global_position
	for jump: int in jumps:
		_claim(start + Vector3.FORWARD * 90.0, jump, jump * 2 + 1)
		_claim(start + Vector3.FORWARD * metres * (jump + 1), jump + 1, jump * 2 + 2)


func _claim(position: Vector3, returns_ahead: int, order: int) -> void:
	var there: BodySnapshot = RemoteWizard.snapshot_of(wizard())
	there.position = position
	there.time = crew().get_clock() + order * 0.002
	there.teleports = crew()._teleports + returns_ahead
	crew().request_move.rpc_id(NetworkManagerNode.HOST_ID, there.to_bytes())


@rpc("authority", "call_remote", "reliable")
func stand_at(position: Vector3) -> void:
	wizard().global_position = position


func _me() -> int:
	return multiplayer.get_unique_id()


func _moved(slot: int, from: int, to: int) -> float:
	var start: Vector3 = track[from][slot]["at"]
	return start.distance_to(track[to][slot]["at"])


func _wizards() -> Dictionary[int, Dictionary]:
	var found: Dictionary[int, Dictionary] = {}
	for body: Node in get_tree().get_nodes_in_group(&"players"):
		var slot: int = _slot_shown(body)
		var airborne: bool = not bool(body.call(&"is_grounded"))
		if airborne and not _airborne.get(slot, false) and (body as CharacterBody3D).velocity.y > 2.0:
			_jumps[slot] = _jumps.get(slot, 0) + 1
		_airborne[slot] = airborne
		found[slot] = {
			"at": (body as Node3D).global_position,
			"still": (body as CharacterBody3D).velocity.length() < 0.01,
			"jumps": _jumps.get(slot, 0),
			"crouching": body.call(&"is_crouching"),
			"tumbled": body.call(&"is_tumbled"),
			"hat": (body.get_node(^"VisualRoot") as WizardVisual).is_cosmetic_visible(&"hat"),
		}
	return found


## A game knows the others by the name over their heads.
func _slot_shown(wizard_body: Node) -> int:
	if wizard_body is RemoteWizard:
		return (wizard_body.get_node(^"NameLabel") as Label3D).text.to_int() - 1
	return _net.slot_of(_me())


func _report(viewer: int) -> Dictionary:
	return reports.get(_net.peer_at(viewer), {"wizards": {}, "returns": 0})


## What the game of `viewer` shows of the wizard on `slot`.
func shown(viewer: int, slot: int) -> Dictionary:
	return (_report(viewer)["wizards"] as Dictionary).get(slot, {})


func own_place(slot: int) -> Vector3:
	return shown(slot, slot).get("at", Vector3.INF)


## Where the host has it.
func place(slot: int) -> Vector3:
	return shown(0, slot).get("at", Vector3.INF)


func places() -> Array[Vector3]:
	return Array(range(4).map(place), TYPE_VECTOR3, &"", null)


## How many games show that wizard right there.
func seen_at(slot: int, there: Vector3) -> int:
	return range(4).filter(func(viewer: int) -> bool:
		return there.distance_to(shown(viewer, slot).get("at", Vector3.INF)) < SAME_PLACE_M).size()


## Everyone stands still and every game agrees on where.
func at_rest() -> bool:
	return range(4).all(func(slot: int) -> bool:
		return count(slot, "still", true) == 4 and seen_at(slot, place(slot)) == 4)


func count(slot: int, what: String, value: Variant) -> int:
	return range(4).filter(func(viewer: int) -> bool:
		return shown(viewer, slot).get(what) == value).size()


func games_showing(wizards: int) -> int:
	return range(4).filter(func(viewer: int) -> bool:
		return (_report(viewer)["wizards"] as Dictionary).size() == wizards).size()


## How often a game showed a wizard being put back, all games together.
func returns() -> int:
	return range(4).reduce(func(total: int, viewer: int) -> int:
		return total + int(_report(viewer)["returns"]), 0)

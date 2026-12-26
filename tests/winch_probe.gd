class_name WinchProbe
extends BroomProbe
## BroomProbe for the checks of the winch and the crates: also tells what each game
## shows of the hook, the crane, the horn, whoever falls, the arena's crates and the sparks
## where one hits hard, and measures on the host whether they all show a crate in the same
## place. The loot and the carts of the island have checks of their own (night_sale_check,
## magnet_check). A guest sees everything a tenth of a second late (CONTRACTS 7.1), so what
## counts for a loose crate is how far it is from the way the host's crate just came, and
## for a held one whose hands it is in. In a guest's game it also reads the speed of the
## broom and the loose crates again after the physics step, which must leave the host's.

const PAD: int = 0
const SHOP: int = 1
const BOOK: int = 2
## A lost message holds up those behind it: on a bad connection a report is a second old.
const TRAIL_TICKS: int = 120
## Only ends a walk that something blocks.
const WALK_TICKS: int = 900

## On the host, in metres, the worst since they were last set to 0.
var worst_off_path_m: float = 0.0
var worst_off_hands_m: float = 0.0
## On the host: the game last told to walk says that its wizard stopped.
var walk_ended: bool = false

var _trail: Array[Array] = []
var _hears_tools: bool = false
var _tools: Array[String] = []
var _sparks: Array[Vector3] = []
## Guests only: the velocity each body got from the host in the last tick, by instance id.
var _given: Dictionary[int, Vector3] = {}
var _worst_misread: float = 0.0


func _ready() -> void:
	super()
	get_tree().physics_frame.connect(_read_again)


func crate(index: int) -> SharedCrate:
	return get_tree().current_scene.get_node(^"Crates").get_child(index) as SharedCrate


func rescue() -> RescueSync:
	return get_tree().current_scene.get_node(^"RescueSync") as RescueSync


func _observe() -> Dictionary:
	var report: Dictionary = super()
	var shown: Broom = broom()
	if not _hears_tools:
		_hears_tools = true
		shown.get_winch().fired.connect(_tools.append.bind("fired"))
		shown.get_winch().caught.connect(_tools.append.bind("caught"))
		shown.get_winch().let_go.connect(_tools.append.bind("let go"))
		shown.get_horn().blown.connect(_tools.append.bind("horn"))
		shown.get_cargo().cargo_slid.connect(func(held: bool) -> void:
			_tools.append("cargo held" if held else "cargo lost"))
		shown.get_node(^"../VfxDirector").child_entered_tree.connect(func(effect: Node) -> void:
			if effect is FragileImpact:
				# The director puts it in its place right after adding it.
				(func() -> void: _sparks.append((effect as Node3D).global_position)).call_deferred())
	var crates: Array[SharedCrate] = []
	crates.assign(shown.get_node(^"../Crates").get_children().slice(0, BOOK + 1))
	report.merge({
		"crates": crates.map(func(one: SharedCrate) -> Vector3: return one.global_position),
		"holders": crates.map(_holder_shown),
		"helpers": crates.map(_helper_shown),
		"integrity": crates.map(func(one: SharedCrate) -> int:
			return roundi(ItemWorth.integrity_of(one) * 100.0)),
		"basket": shown.get_cargo().get_items().map(func(item: CargoItem) -> int:
			return crates.find(item.body)),
		"hook": shown.get_winch().get_state(),
		"aims": shown.get_winch().get_sight().has_target(),
		"crane": shown.get_crane().is_on(),
		"tools": _tools,
		"sparks": _sparks,
		"misread": _worst_misread,
		"falls": range(4).map(rescue().fall_of),
		"open_hats": get_tree().get_nodes_in_group(&"players").filter(func(body: Node) -> bool:
			return HatParachute.of(body).is_open()).map(_slot_shown),
	})
	if not multiplayer.is_server():
		_given[shown.get_instance_id()] = shown.linear_velocity
		for index: int in crates.size():
			if report["holders"][index] < 0 and not index in report["basket"]:
				_given[crates[index].get_instance_id()] = crates[index].linear_velocity
	return report


## At the start of a tick, before anything of the game runs in it.
func _read_again() -> void:
	for id: int in _given:
		if is_instance_id_valid(id):
			var body: RigidBody3D = instance_from_id(id) as RigidBody3D
			_worst_misread = maxf(_worst_misread, body.linear_velocity.distance_to(_given[id]))
	_given.clear()


## The slot of the wizard whose hands have it in this game, or -1.
func _holder_shown(one: SharedCrate) -> int:
	var hands: CarryHands = CarryHands.on(one)
	return _slot_shown(hands.get_parent()) if hands != null else -1


## The same for its other end.
func _helper_shown(one: SharedCrate) -> int:
	var hands: CarryHands = CarryHands.on(one)
	return _slot_shown(hands.get_helper().get_parent()) if hands != null and hands.is_shared() else -1


@rpc("any_peer", "call_local", "reliable")
func tell(report: Dictionary) -> void:
	super(report)
	if multiplayer.get_remote_sender_id() == NetworkManagerNode.HOST_ID:
		_trail.append(report["crates"])
		if _trail.size() > TRAIL_TICKS:
			_trail.pop_front()
	for index: int in report["crates"].size():
		var there: Vector3 = report["crates"][index]
		var holder: int = report["holders"][index]
		if holder >= 0:
			var chest: Vector3 = report["wizards"][holder]["at"] + Vector3.UP * CarryHands.CHEST_HEIGHT
			worst_off_hands_m = maxf(worst_off_hands_m, there.distance_to(chest))
		else:
			worst_off_path_m = maxf(worst_off_path_m, _trail.map(func(crates: Array) -> float:
				return there.distance_to(crates[index])).min())


func forget_crates() -> void:
	worst_off_path_m = 0.0
	worst_off_hands_m = 0.0


## Walks that game's wizard there, along the arena until row_m is left that way and
## then across until near_m is left. Its own screen says when to stop: the host sees it
## late, by which time it would be past the place.
@rpc("authority", "call_local", "reliable")
func walk_to(there: Vector3, row_m: float, near_m: float) -> void:
	var at: Vector3 = wizard().global_position
	await _walk(KEY_W if at.z > there.z else KEY_S,
			func() -> bool: return absf(wizard().global_position.z - there.z) < row_m)
	await _walk(KEY_D if at.x < there.x else KEY_A,
			func() -> bool: return wizard().global_position.distance_to(there) < near_m)
	told_walk_ended.rpc_id(NetworkManagerNode.HOST_ID)


func _walk(key: Key, is_there: Callable) -> void:
	press(key, true)
	for tick: int in WALK_TICKS:
		if is_there.call():
			break
		await get_tree().physics_frame
	press(key, false)


@rpc("any_peer", "call_local", "reliable")
func told_walk_ended() -> void:
	walk_ended = true


## Turns the camera of that game to a place, as its mouse would.
@rpc("authority", "call_local", "reliable")
func look_at(place_there: Vector3) -> void:
	var rig: ThirdPersonCamera = wizard().get_node(^"CameraRig") as ThirdPersonCamera
	var camera: Camera3D = get_viewport().get_camera_3d()
	var now: Vector3 = -camera.global_basis.z
	var wanted: Vector3 = (place_there - Winch.eye_of(wizard())).normalized()
	rig.apply_look_delta(angle_difference(atan2(-now.x, -now.z), atan2(-wanted.x, -wanted.z)),
			asin(wanted.y) - asin(now.y))


@rpc("authority", "call_local", "reliable")
func click() -> void:
	RoomCheck.press_mouse(MOUSE_BUTTON_LEFT, true)
	await get_tree().create_timer(0.1).timeout
	RoomCheck.press_mouse(MOUSE_BUTTON_LEFT, false)


## Casts the spell in hand.
@rpc("authority", "call_local", "reliable")
func right_click() -> void:
	RoomCheck.press_mouse(MOUSE_BUTTON_RIGHT, true)
	await get_tree().create_timer(0.1).timeout
	RoomCheck.press_mouse(MOUSE_BUTTON_RIGHT, false)


@rpc("authority", "call_local", "reliable")
func press_pad(button: JoyButton, down: bool) -> void:
	RoomCheck.press_pad(button, down)


## Everything a changed game could send to have a crate, the hook or the crane. What
## only the host may tell goes to another guest alone: the host would notice and tell
## everybody how it really is.
@rpc("authority", "call_remote", "reliable")
func cheat_at_crates(victim: int) -> void:
	var host: int = NetworkManagerNode.HOST_ID
	var crates: CrateSync = get_tree().current_scene.get_node(^"CrateSync") as CrateSync
	for index: int in [PAD, SHOP, BOOK, -1, 99]:
		crates.request_hands.rpc_id(host, PlayerHands.Act.GRAB, index, Vector3.FORWARD, 0.0)
	for act: SeatController.Act in [SeatController.Act.WINCH, SeatController.Act.CRANE, SeatController.Act.HORN]:
		sync().request_act.rpc_id(host, act, Vector3.DOWN)
	var places: Array[PackedByteArray] = []
	places.resize(crates.get_node(^"../Crates").get_child_count())
	places.fill(_far_from_now().to_bytes())
	crates.share_places.rpc_id(victim, places)
	crates.share_holder.rpc_id(victim, PAD, _me(), 0, Vector3.UP)
	crates.share_basket.rpc_id(victim, PackedInt32Array([SHOP]), PackedFloat32Array([0.0]))


## Made-up numbers from somebody who may ask.
@rpc("authority", "call_remote", "reliable")
func throw_nowhere() -> void:
	var crates: CrateSync = get_tree().current_scene.get_node(^"CrateSync") as CrateSync
	for aim: Vector3 in [Vector3(NAN, 0.0, 0.0), Vector3(INF, 0.0, 0.0)]:
		crates.request_hands.rpc_id(NetworkManagerNode.HOST_ID, PlayerHands.Act.THROW, -1, aim, 1.0)
	crates.request_hands.rpc_id(NetworkManagerNode.HOST_ID, PlayerHands.Act.THROW, -1, Vector3.FORWARD, NAN)
	crates.request_hands.rpc_id(NetworkManagerNode.HOST_ID, 77 as PlayerHands.Act, -1, Vector3.FORWARD, 1.0)


## Everything a changed game could send to be rescued, heard or helped, or to have
## that of somebody else. What only the host may tell goes to the host and a guest.
@rpc("authority", "call_remote", "reliable")
func cheat_at_rescue(victim: int) -> void:
	var host: int = NetworkManagerNode.HOST_ID
	rescue().request_call.rpc_id(host)
	for slot: int in [-1, 0, 2, 99]:
		rescue().request_help.rpc_id(host, slot)
	for target: int in [host, victim]:
		rescue().share_fall.rpc_id(target, 2, RescueSync.Fall.LOST, 0)
		rescue().share_call.rpc_id(target, 2)
		rescue().share_help.rpc_id(target, 2)

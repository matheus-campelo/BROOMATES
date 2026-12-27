class_name CrateSync
extends Node
## Keeps the shared crates of a room in step (CONTRACTS 7.5). Only the host moves
## them: every player, the host's own too, asks for what its hands want, and the host
## answers with who holds each crate, what is in the broom's basket and where the
## loose ones are. A held or stowed crate follows its wizard or the broom with the
## same code on every computer, so it never trails behind them.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- GreyboxArena, WizardPlayer, WizardCrew, Broom, BroomSync
##       |- Crates (Node3D) > SharedCrate, one or more
##       '- CrateSync (Node, after all of them)

var _crates: Array[SharedCrate] = []
## Indexes of the crates in the basket, from the bottom up, and to which side of the
## broom each one weighs.
var _basket: PackedInt32Array = []
var _laterals: PackedFloat32Array = []

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _arena: GreyboxArena = $"../GreyboxArena"
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _broom_sync: BroomSync = $"../BroomSync"
@onready var _cargo: BroomCargo = $"../Broom/BroomCargo"
@onready var _winch: Winch = $"../Broom/Winch"
@onready var _wizard: WizardPlayer = $"../WizardPlayer"
@onready var _hands: PlayerHands = $"../WizardPlayer/HandsController"
@onready var _camera: Camera3D = $"../WizardPlayer/CameraRig/SpringArm3D/Camera3D"


func _ready() -> void:
	process_physics_priority = 3  # after hands and basket have placed what they hold
	_crates.assign($"../Crates".get_children())
	_hands.host_decides = true
	_hands.asked.connect(_on_asked)
	if multiplayer.is_server():
		_crew.guest_entered.connect(_tell_everything)
		_arena.body_placed.connect(_on_body_placed)
		return
	for crate: SharedCrate in _crates:
		crate.follow_host()
		crate.placed.connect(_arena.body_placed.emit)


func _physics_process(delta: float) -> void:
	if _net.state == NetworkManagerNode.OFFLINE:
		return
	if multiplayer.is_server():
		_notice_hands()
		_notice_basket()
		if Engine.get_physics_frames() % WizardCrew.TICKS_PER_SEND == 0:
			_send_places()
		return
	_match_hands()
	for crate: SharedCrate in _crates:
		crate.advance(_crew.get_clock(), delta, not _is_loose(crate))
		crate.give_way_to(_wizard)


func _on_asked(act: PlayerHands.Act, body: RigidBody3D, charge: float) -> void:
	request_hands.rpc_id(NetworkManagerNode.HOST_ID, act, _crates.find(body),
			-_camera.global_basis.z, charge)


## Any player to the host: my hands want this. crate is -1 unless they grab one.
@rpc("any_peer", "call_local", "reliable")
func request_hands(act: PlayerHands.Act, crate: int, aim: Vector3, charge: float) -> void:
	if multiplayer.is_server():
		hands_for(_crew.wizard_of(multiplayer.get_remote_sender_id()), act, crate, aim, charge)


## Host handler for hand acts (also called directly by local training P2).
func hands_for(wizard: CharacterBody3D, act: PlayerHands.Act, crate: int,
		aim: Vector3, charge: float) -> void:
	if not multiplayer.is_server() or wizard == null or SeatController.of(wizard).is_seated() \
			or bool(wizard.call(&"is_tumbled")):
		return
	var hands: CarryHands = CarryHands.of(wizard)
	var item: LootItem = hands.get_held_body() as LootItem
	if not hands.is_busy():
		if act == PlayerHands.Act.GRAB and crate >= 0 and crate < _crates.size():
			_give(_crates[crate], hands)
		elif act == PlayerHands.Act.TAKE_OUT:
			hands.take_out()
	elif act == PlayerHands.Act.PUT_DOWN:
		if item != null:
			item.soften()
		hands.put_down()
	elif act == PlayerHands.Act.THROW and aim.is_finite() and is_finite(charge):
		hands.release_held(hands.throw_velocity(aim.normalized(), charge))
	elif act in [PlayerHands.Act.USE, PlayerHands.Act.STOP_USE] and item != null:
		item.press(act == PlayerHands.Act.USE)


func index_of(body: RigidBody3D) -> int:
	return _crates.find(body)


func _give(crate: SharedCrate, hands: CarryHands) -> void:
	if not GrabTargeting.can_be_taken(crate):
		var peer: int = _crew.peer_of(hands.get_parent())
		var reason: StringName = &"book_taken" if crate is Grimoire else &"crate_taken"
		if peer > 0:
			_broom_sync.refuse.rpc_id(peer, reason)
		else:
			_broom_sync.refuse(reason)
	elif hands.can_reach(crate):
		hands.take(crate)


## Host only: out of the hands, the basket or the hook that has it.
func take_back(crate: SharedCrate) -> void:
	var hands: CarryHands = CarryHands.on(crate)
	if hands != null:
		hands.release_held(Vector3.ZERO)
	_cargo.take(crate)
	if _winch.get_load() == crate:
		_winch.use(Vector3.ZERO, Vector3.DOWN)


## Host to guest: who has this crate in hands now and who has its other end, 0 for
## nobody, and how fast it left the last hands.
@rpc("authority", "call_remote", "reliable")
func share_holder(crate: int, holder: int, helper: int, launch: Vector3) -> void:
	_crates[crate].holder = holder
	_crates[crate].helper = helper
	_crates[crate].launch = launch


## Host to guest: what is in the basket.
@rpc("authority", "call_remote", "reliable")
func share_basket(crates: PackedInt32Array, laterals: PackedFloat32Array) -> void:
	_basket = crates
	_laterals = laterals


## Host to guest: where the crates are.
@rpc("authority", "call_remote", "unreliable")
func share_places(places: Array[PackedByteArray]) -> void:
	for index: int in places.size():
		_crates[index].receive(places[index], RoomClock.real())


func _notice_hands() -> void:
	for index: int in _crates.size():
		var crate: SharedCrate = _crates[index]
		var hands: CarryHands = CarryHands.on(crate)
		var holder: int = 0
		var helper: int = 0
		if hands != null:
			hands.drop_lost_helper()
			holder = _crew.peer_of(hands.get_parent())
			helper = _crew.peer_of(hands.get_helper().get_parent()) if hands.is_shared() else 0
		if holder != crate.holder or helper != crate.helper:
			crate.holder = holder
			crate.helper = helper
			crate.launch = crate.linear_velocity
			for guest: int in _crew.get_guests():
				share_holder.rpc_id(guest, index, holder, helper, crate.launch)


func _notice_basket() -> void:
	var crates: PackedInt32Array = []
	var laterals: PackedFloat32Array = []
	for item: CargoItem in _cargo.get_items():
		crates.append(_crates.find(item.body))
		laterals.append(item.lateral_m)
	if crates != _basket:
		_basket = crates
		_laterals = laterals
		for guest: int in _crew.get_guests():
			share_basket.rpc_id(guest, _basket, _laterals)


func _send_places() -> void:
	var places: Array[PackedByteArray] = []
	for crate: SharedCrate in _crates:
		places.append(crate.to_bytes(_crew.get_clock()))
	for guest: int in _crew.get_guests():
		share_places.rpc_id(guest, places)


func _tell_everything(guest: int) -> void:
	for index: int in _crates.size():
		share_holder.rpc_id(guest, index, _crates[index].holder, _crates[index].helper, Vector3.ZERO)
	share_basket.rpc_id(guest, _basket, _laterals)


## Out of old hands, then in and out of the basket, then into new hands: a crate is
## never in two of them. A wizard this computer has not heard of yet gets it later, and
## so does everybody a piece of loot whose kind it has not heard, or it would be light and
## without a layer in there.
func _match_hands() -> void:
	for crate: SharedCrate in _crates:
		var hands: CarryHands = CarryHands.on(crate)
		if hands != null and _crew.peer_of(hands.get_parent()) != crate.holder:
			hands.release_held(crate.launch)
	var stowed: Array[RigidBody3D] = []
	var laterals: PackedFloat32Array = []
	for place: int in _basket.size():
		if _crates[_basket[place]].visible:
			stowed.append(_crates[_basket[place]])
			laterals.append(_laterals[place])
	_cargo.show_load(stowed, laterals)
	for crate: SharedCrate in _crates:
		var hands: CarryHands = _ready_hands(crate.holder)
		if hands != null and crate.visible and _is_loose(crate):
			hands.grab_body(crate)
		if hands != null and hands.get_held_body() == crate:
			hands.share_with(_ready_hands(crate.helper))


## One that just fell let go here before the host could say so.
func _ready_hands(peer_id: int) -> CarryHands:
	var wizard: CharacterBody3D = _crew.wizard_of(peer_id)
	return null if wizard == null or bool(wizard.call(&"is_tumbled")) else CarryHands.of(wizard)


func _is_loose(crate: SharedCrate) -> bool:
	return CarryHands.on(crate) == null and not _cargo.holds(crate)


func _on_body_placed(body: Node3D, _at: Vector3, reason: GreyboxArena.Move) -> void:
	if body is SharedCrate:
		(body as SharedCrate).teleports = ((body as SharedCrate).teleports + 1) % 256
		(body as SharedCrate).reason = reason

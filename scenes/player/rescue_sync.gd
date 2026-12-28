class_name RescueSync
extends Node
## What becomes of a wizard who falls off the island, and who helps whom to stand up
## (GDD 3.2, CONTRACTS 7.6). The hat opens as a parachute for a while: a winch that
## hooks it brings its wizard aboard for free. After that the group pays for a
## teleport to the broom, and what the wizard held loses part of its worth. The host
## decides all of it, and every computer shows it with the same code.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- GreyboxArena, VfxDirector, WizardPlayer, WizardCrew, Broom, BroomSync
##       |- Crates, CrateSync
##       |- RescueSync (Node, after all of them)
##       '- Expedition

## HOISTED and RESCUED last for one tick: how the wizard got back aboard.
enum Fall { NONE, GLIDING, HOOKED, LOST, HOISTED, RESCUED }

const GLIDE_SEC: float = 6.0
const RESCUE_SEC: float = 8.0
const CALL_WAIT_SEC: float = 1.0
## How short the rope gets before whoever hangs from it is aboard.
const ABOARD_M: float = 1.2
const ITEM_LOSS: float = 0.2
## How much further away than on its own screen a guest may be on the host's.
const LATE_M: float = 1.5

## All by slot. The seconds do not run while a wizard hangs from the winch.
var _falls: Array[Fall] = []
var _seconds: PackedFloat32Array = []
var _price: int = 0
## Host only: when each one may call again.
var _call_again_at: PackedFloat32Array = []

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _economy: EconomyManagerNode = get_node(^"/root/EconomyManager")
@onready var _arena: GreyboxArena = $"../GreyboxArena"
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _wizard: WizardPlayer = $"../WizardPlayer"
@onready var _input: PlayerInput = $"../WizardPlayer/PlayerInput"
@onready var _broom: Broom = $"../Broom"
@onready var _winch: Winch = _broom.get_winch()
@onready var _expedition: Expedition = $"../Expedition"
@onready var _news: RescueNews = RescueNews.new(get_parent())


func _ready() -> void:
	process_physics_priority = 3  # after the winch, or the copy of it, has moved
	_falls.resize(NetworkManagerNode.MAX_PLAYERS)
	_falls.fill(Fall.NONE)
	_seconds.resize(NetworkManagerNode.MAX_PLAYERS)
	_call_again_at.resize(NetworkManagerNode.MAX_PLAYERS)
	_arena.rescues_wizards = true
	var arbiter: InteractionArbiter = _wizard.get_node(^"InteractionArbiter")
	arbiter.assist_asked.connect(func(friend: RemoteWizard) -> void:
		request_help.rpc_id(NetworkManagerNode.HOST_ID, _crew.slot_of(friend)))
	if multiplayer.is_server():
		_crew.guest_entered.connect(_tell_falls)


func _physics_process(delta: float) -> void:
	if _net.state == NetworkManagerNode.OFFLINE:
		return
	for slot: int in _falls.size():
		if _falls[slot] == Fall.GLIDING or _falls[slot] == Fall.LOST:
			_seconds[slot] += delta
		if multiplayer.is_server():
			_judge(slot)
		_dress(slot)
	var mine: int = _crew.slot_of(_wizard)
	if mine < 0:
		return
	_news.tell_faller(_falls[mine], _seconds[mine], _price)
	if _falls[mine] == Fall.GLIDING and _input.ping_just_pressed:
		request_call.rpc_id(NetworkManagerNode.HOST_ID)


func fall_of(slot: int) -> Fall:
	return _falls[slot]


func _judge(slot: int) -> void:
	var wizard: CharacterBody3D = _crew.wizard_at(slot)
	var fall: Fall = _fall_now(wizard, _seconds[slot])
	if fall == _falls[slot]:
		return
	_price = 0 if _expedition.is_free_training() else _economy.rescue_cost()
	share_fall(slot, fall, _price)
	for guest: int in _crew.get_guests():
		share_fall.rpc_id(guest, slot, fall, _price)
	if fall == Fall.HOISTED or fall == Fall.RESCUED:
		_bring_aboard(wizard, fall)


func _fall_now(wizard: CharacterBody3D, seconds: float) -> Fall:
	if wizard == null or SeatController.of(wizard).is_seated():
		return Fall.NONE
	if _winch.get_load() == wizard:
		return Fall.HOISTED if _winch.get_rope_length() < ABOARD_M else Fall.HOOKED
	if not _arena.is_in_abyss(wizard.global_position):
		return Fall.NONE
	if seconds >= RESCUE_SEC:
		return Fall.RESCUED
	return Fall.GLIDING if seconds < GLIDE_SEC else Fall.LOST


## The teleport costs, the fall does not: whoever is hoisted keeps everything.
func _bring_aboard(wizard: CharacterBody3D, how: Fall) -> void:
	var hands: CarryHands = CarryHands.of(wizard)
	var item: RigidBody3D = hands.get_held_body()
	hands.force_drop()
	if how == Fall.RESCUED:
		if _price > 0:
			_economy.pay_rescue()
		if item != null and not item is Grimoire:  # which is worth what is written in it
			ItemWorth.wear(item, ITEM_LOSS)
	elif item != null:
		_broom.get_cargo().deposit(item, item.global_position)
	if not _broom.has_free_seat():
		_arena.return_wizard(wizard, BodySnapshot.Move.RESCUED)
		return
	# Placed first, or what its computer sent from down there would still count.
	_arena.place(wizard, _broom.global_position + Vector3.UP, BodySnapshot.Move.RESCUED)
	_broom.claim_seat(wizard)


## Host to guest: what this wizard's fall came to, and what a rescue costs tonight.
@rpc("authority", "call_remote", "reliable")
func share_fall(slot: int, fall: Fall, price: int) -> void:
	if fall == Fall.NONE:
		_seconds[slot] = 0.0
	_news.announce(_crew.wizard_at(slot), _falls[slot], fall, price)
	_falls[slot] = fall
	_price = price
	# Before the seat, which keeps the layers of whoever sits down, hears of it.
	_dress(slot)


func _tell_falls(guest: int) -> void:
	for slot: int in _falls.size():
		if _falls[slot] != Fall.NONE:
			share_fall.rpc_id(guest, slot, _falls[slot], _price)


## Every tick, because a wizard that this computer had not heard of yet may show up.
func _dress(slot: int) -> void:
	var wizard: CharacterBody3D = _crew.wizard_at(slot)
	if wizard == null:
		return
	var is_open: bool = _falls[slot] == Fall.GLIDING or _falls[slot] == Fall.HOOKED
	HatParachute.of(wizard).set_open(is_open)
	wizard.set_collision_layer_value(WinchAim.TARGET_LAYER, is_open)
	if wizard is WizardPlayer:
		(wizard as WizardPlayer).air.is_gliding = is_open
	elif wizard is RemoteWizard:
		(wizard as RemoteWizard).is_hanging = _falls[slot] == Fall.HOOKED
	# A guest hears of the catch before its copy of the hook gets there.
	if _falls[slot] == Fall.HOOKED and _winch.get_state() == Winch.State.CAUGHT:
		wizard.global_position += _winch.get_hook_position() - WinchAim.hook_point(wizard)
		wizard.velocity = Vector3.ZERO


## Any player to the host: I am falling here.
@rpc("any_peer", "call_local", "reliable")
func request_call() -> void:
	var slot: int = _crew.slot_of(_crew.wizard_of(multiplayer.get_remote_sender_id()))
	var now: float = RoomClock.real()
	if (not multiplayer.is_server() or slot < 0 or _falls[slot] != Fall.GLIDING
			or now < _call_again_at[slot]):
		return
	_call_again_at[slot] = now + CALL_WAIT_SEC
	share_call(slot)
	for guest: int in _crew.get_guests():
		share_call.rpc_id(guest, slot)


## Host to guest: this one is falling and calls its friends.
@rpc("authority", "call_remote", "reliable")
func share_call(slot: int) -> void:
	_news.call_out(_crew.wizard_at(slot))


## Any player to the host: I am pulling that one up. Hands that carry have none free.
@rpc("any_peer", "call_local", "reliable")
func request_help(slot: int) -> void:
	var helper: CharacterBody3D = _crew.wizard_of(multiplayer.get_remote_sender_id())
	var friend: CharacterBody3D = _crew.wizard_at(slot)
	if (not multiplayer.is_server() or helper == null or friend == null or helper == friend
			or SeatController.of(helper).is_seated() or bool(helper.call(&"is_tumbled"))
			or CarryHands.of(helper).is_busy()
			or helper.global_position.distance_to(friend.global_position)
					> InteractionArbiter.ASSIST_RANGE_M + LATE_M
			or not bool(friend.call(&"assist_recovery"))):
		return
	_arena.show_help(friend)
	for guest: int in _crew.get_guests():
		share_help.rpc_id(guest, slot)


## Host to guest: somebody is pulling this one up. Only its own computer can shorten
## the tumble.
@rpc("authority", "call_remote", "reliable")
func share_help(slot: int) -> void:
	var friend: CharacterBody3D = _crew.wizard_at(slot)
	if friend == null:
		return
	friend.call(&"assist_recovery")
	_arena.show_help(friend)

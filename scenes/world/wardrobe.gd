class_name Wardrobe
extends Node
## Who wears which hat and beard (GDD 4.1 and 6.3, CONTRACTS 7.11). Any player buys one for
## the group or puts one on at the stands beside the mirror, only the host decides, and
## every computer dresses all the wizards the same.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- VfxDirector, WizardPlayer, WizardCrew
##       |- HubIsland (Haven) > MirrorCorner > CosmeticStand...
##       '- Wardrobe (Node, after all of them)

const SLOTS: Array[StringName] = [WizardCosmetics.SLOT_HAT, WizardCosmetics.SLOT_BEARD]
const NOBODY: int = -1

var _stands: Array[CosmeticStand] = []
## By the player's place in the room, the id of what each slot wears. A slot that is not
## there has what the wizard comes with.
var _looks: Dictionary[int, Dictionary] = {}
## Host only, by person, for the guest who drops out and comes back.
var _looks_of_guests: Dictionary[String, Dictionary] = {}

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _economy: EconomyManagerNode = get_node(^"/root/EconomyManager")
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _vfx: VfxDirector = $"../VfxDirector"
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _wizard: WizardPlayer = $"../WizardPlayer"


func _ready() -> void:
	_stands.assign(get_tree().get_nodes_in_group(CosmeticStand.GROUP))
	for stand: CosmeticStand in _stands:
		stand.point.confirmed.connect(func() -> void:
			request_cosmetic.rpc_id(NetworkManagerNode.HOST_ID, stand.cosmetic.id))
	if multiplayer.is_server():
		_looks[_net.slot_of(NetworkManagerNode.HOST_ID)] = _economy.cosmetics_equipped.duplicate()
		_crew.guest_entered.connect(_dress_guest)


func _physics_process(_delta: float) -> void:
	_dress_all()
	var near: Interactable = Interactable.near(_wizard)
	var mine: Dictionary = _look_of(_wizard)
	for stand: CosmeticStand in _stands:
		stand.is_near = near == stand.point
		stand.is_worn = mine.get(stand.cosmetic.slot) == stand.cosmetic.id


## Any player to the host: my wizard puts this on, or takes it off if it wears it. The
## group buys it first if it is not theirs yet.
@rpc("any_peer", "call_local", "reliable")
func request_cosmetic(id: StringName) -> void:
	var peer_id: int = multiplayer.get_remote_sender_id()
	var stand: CosmeticStand = _stand_of(id)
	if (not multiplayer.is_server() or stand == null
			or not stand.point.is_used_by(_crew.wizard_of(peer_id), RescueSync.LATE_M)):
		return
	var is_theirs: bool = _economy.has_cosmetic(stand.cosmetic)
	if not is_theirs and not _economy.buy_cosmetic(stand.cosmetic):
		return
	var part: StringName = stand.cosmetic.slot
	var look: Dictionary = _looks.get_or_add(_net.slot_of(peer_id), {})
	if look.get(part) == id:
		look.erase(part)
	else:
		look[part] = id
	if peer_id == NetworkManagerNode.HOST_ID:
		_economy.equip_cosmetic(part, look.get(part, &""))
	else:
		_looks_of_guests[_net.person_of(peer_id)] = look
	_tell(_net.slot_of(peer_id))


## Host to guest: what everybody wears, and who has just changed.
@rpc("authority", "call_remote", "reliable")
func share_looks(looks: Dictionary[int, Dictionary], changed: int) -> void:
	_looks = looks
	_dress_all()
	var wizard: Node3D = _crew.wizard_at(changed) if changed != NOBODY else null
	if wizard == null:
		return
	if wizard == _wizard:
		_put_back_on()
	var head: Vector3 = _visual_of(wizard).get_cosmetic_spawn_position(WizardCosmetics.SLOT_HAT)
	_vfx.play_dust_at(head, 0.6)
	_audio.play_at(&"hat_bounce", head)


func _tell(changed: int) -> void:
	for guest: int in _crew.get_guests():
		share_looks.rpc_id(guest, _looks, changed)
	share_looks(_looks, changed)


## The place in the room may have been somebody else's.
func _dress_guest(guest: int) -> void:
	_looks[_net.slot_of(guest)] = _looks_of_guests.get(_net.person_of(guest), {})
	_tell(NOBODY)


## A wizard may appear after the news of what it wears.
func _dress_all() -> void:
	for slot: int in NetworkManagerNode.MAX_PLAYERS:
		var wizard: Node3D = _crew.wizard_at(slot)
		if wizard == null:
			continue
		var look: Dictionary = _looks.get(slot, {})
		for part: StringName in SLOTS:
			var stand: CosmeticStand = _stand_of(look.get(part, &""))
			_visual_of(wizard).wear(part, stand.cosmetic if stand != null else null)


## A hat chosen at the mirror goes on the head, wherever the one from before was lying.
func _put_back_on() -> void:
	for part: StringName in SLOTS:
		(_wizard.get_node(^"WizardCosmetics") as WizardCosmetics).recover(part)


func _look_of(wizard: Node3D) -> Dictionary:
	return _looks.get(_crew.slot_of(wizard), {})


func _visual_of(wizard: Node3D) -> WizardVisual:
	return wizard.get_node(^"VisualRoot") as WizardVisual


func _stand_of(id: StringName) -> CosmeticStand:
	for stand: CosmeticStand in _stands:
		if stand.cosmetic.id == id:
			return stand
	return null

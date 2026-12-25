class_name BroomShop
extends Node
## The workshop's end of the brooms (GDD 3.2, CONTRACTS 7.10): any player buys at a
## stand, only the host sells, and on every computer the group's broom becomes the model
## that EconomyManager says it is, after a save was read or a quota was missed too.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- VfxDirector, WizardPlayer, WizardCrew, Broom
##       |- HubIsland (Haven) > Workshop > BroomStand...
##       '- BroomShop (Node, after all of them)

const KIT: StringName = &"Kit"
const POP_S: float = 0.5

var _stands: Array[BroomStand] = []

@onready var _economy: EconomyManagerNode = get_node(^"/root/EconomyManager")
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _vfx: VfxDirector = $"../VfxDirector"
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _hud: PlayerHud = $"../WizardPlayer/PlayerHud"
@onready var _broom: Broom = $"../Broom"
@onready var _plain: Node3D = $"../Broom/Visual"


func _ready() -> void:
	_stands.assign(get_tree().get_nodes_in_group(BroomStand.GROUP))
	for stand: BroomStand in _stands:
		stand.show_on(_plain)
		stand.point.confirmed.connect(func() -> void:
			request_broom.rpc_id(NetworkManagerNode.HOST_ID, stand.broom.id))
	_economy.progress_changed.connect(_fit)
	_fit()


## Any player to the host.
@rpc("any_peer", "call_local", "reliable")
func request_broom(id: StringName) -> void:
	var stand: BroomStand = _stand_of(id)
	if (not multiplayer.is_server() or stand == null or not stand.point.is_used_by(
			_crew.wizard_of(multiplayer.get_remote_sender_id()), RescueSync.LATE_M)
			or not _economy.buy_broom(stand.broom)):
		return
	for guest: int in _crew.get_guests():
		share_purchase.rpc_id(guest, id)
	share_purchase(id)


## Host to guest, after the coins are gone: the group has another broom.
@rpc("authority", "call_remote", "reliable")
func share_purchase(id: StringName) -> void:
	var stand: BroomStand = _stand_of(id)
	if stand == null:
		return
	stand.stamp()
	_audio.play_at(&"stamp", stand.global_position)
	_audio.play_ui(&"ring_success")
	_vfx.play_ring_glow_at(_broom.global_position)
	# In front of the stand the news would lie over the stamp, and its prompt says the same.
	if not stand.point.is_used_by(_crew.wizard_of(multiplayer.get_unique_id()), 0.0):
		_hud.show_news("%s: é de vocês, esperando no cais" % stand.broom.display_name)


func _stand_of(id: StringName) -> BroomStand:
	for stand: BroomStand in _stands:
		if stand.broom.id == id:
			return stand
	return null


## The seats are the same on all of them, so whoever is aboard stays where they are.
func _fit() -> void:
	var model: BroomData = _economy.broom()
	if model == _broom.data:
		return
	_broom.data = model
	var old: Node = _plain.get_node_or_null(NodePath(KIT))
	if old != null:
		_plain.remove_child(old)
		old.queue_free()
	var apprentice: Node3D = _plain.get_node_or_null(^"Model") as Node3D
	if apprentice != null:
		apprentice.visible = model.kit == null
	if model.kit == null:
		return
	var kit: Node3D = model.make_kit()
	kit.name = KIT
	_plain.add_child(kit)
	kit.scale = Vector3.ONE * 0.6
	create_tween().tween_property(kit, ^"scale", Vector3.ONE, POP_S).set_trans(
			Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

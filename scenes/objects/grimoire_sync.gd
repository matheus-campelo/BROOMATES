class_name GrimoireSync
extends Node
## What the group's grimoire has copied, and its rescue after a fall (CONTRACTS 7.7). Only
## the host measures both, and tells the others in one message. Who holds the book and
## where it is belong to CrateSync.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- GreyboxArena, VfxDirector, WizardPlayer, WizardCrew, Broom, BroomSync
##       |- Crates > Grimoire; CrateSync; Route > Island > SpellAltar, any number
##       '- GrimoireSync (Node, after all of them)

const RESCUE_S: float = 60.0
const NO_ALTAR: int = -1
const RISE_SPEED: float = 5.0
## What the Guild gives whoever loses the book on the very first night (GDD 6.3).
const BUCKET: CosmeticData = preload("res://data/cosmetics/leaky_bucket.tres")

## In tree order, the same on every computer.
var _altars: Array[SpellAltar] = []
## Indexes of altars in the order copied, and the one being copied right now.
var _copied: PackedInt32Array = []
var _copying: int = NO_ALTAR
## Grimoire.SAFE, Grimoire.LOST or the seconds left.
var _drift_s: float = Grimoire.SAFE
## Host only: how long this copy has been going on, and when it is heard again.
var _channel_s: float = 0.0
var _quiet_s: float = 0.0

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _game: GameManagerNode = get_node(^"/root/GameManager")
@onready var _economy: EconomyManagerNode = get_node(^"/root/EconomyManager")
@onready var _noise: NoiseSystemNode = get_node(^"/root/NoiseSystem")
@onready var _hud: PlayerHud = $"../WizardPlayer/PlayerHud"
@onready var _arena: GreyboxArena = $"../GreyboxArena"
@onready var _vfx: VfxDirector = $"../VfxDirector"
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _winch: Winch = $"../Broom/Winch"
@onready var _broom_sync: BroomSync = $"../BroomSync"
@onready var _crates: CrateSync = $"../CrateSync"
@onready var _book: Grimoire = $"../Crates/Grimoire"
@onready var _home: Vector3 = _book.global_position


func _ready() -> void:
	process_physics_priority = 4  # after CrateSync has seen who holds the book
	_altars.assign(get_tree().get_nodes_in_group(SpellAltar.GROUP))
	if multiplayer.is_server():
		_crew.guest_entered.connect(func(guest: int) -> void:
			share_book.rpc_id(guest, _copied, _copying, _drift_s))
		_arena.grimoire_fell.connect(_on_fell)
		_game.night_started.connect(_on_night_started.unbind(2))


func _physics_process(delta: float) -> void:
	if _net.state == NetworkManagerNode.OFFLINE:
		return
	if _drift_s > Grimoire.LOST:
		# Only the host's word loses the book: a guest's clock stops just short of it.
		_drift_s = maxf(_drift_s - delta, Grimoire.LOST if multiplayer.is_server() else delta)
		_book.show_drift(_drift_s)
		if multiplayer.is_server():
			_float(delta)
	if multiplayer.is_server():
		_watch_copy(delta)


## Host only: off its balloon, if it hangs from one.
func rescue() -> void:
	if _drift_s > Grimoire.LOST:
		_book.freeze = false
		_share(_copied, _copying, Grimoire.SAFE)


func _watch_copy(delta: float) -> void:
	var altar: int = _altar_in_reach()
	if altar != _copying:
		_channel_s = 0.0
		_quiet_s = 0.0
		_share(_copied, altar, _drift_s)
	elif altar != NO_ALTAR:
		_channel_s += delta
		_quiet_s -= delta
		if _quiet_s <= 0.0:
			_quiet_s = NoiseSystemNode.DATA.repeat_s
			_noise.emit_noise(_book.global_position, NoiseSystemNode.DATA.copying_m, &"copying")
		if _channel_s >= SpellAltar.COPY_S:
			_share(_copied + PackedInt32Array([altar]), NO_ALTAR, _drift_s)


## The lit altar beside whoever has the book in hands.
func _altar_in_reach() -> int:
	var reader: CharacterBody3D = _crew.wizard_of(_book.holder)
	var altar: int = _altars.find(SpellAltar.near(reader)) if reader != null else NO_ALTAR
	return NO_ALTAR if _copied.has(altar) else altar


func _on_fell() -> void:
	if _book.freeze:
		return  # somebody caught it in the same tick
	_book.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	_book.freeze = true
	_book.global_basis = Basis.IDENTITY
	var air: AABB = _arena.reach.grow(-2.0)
	_book.global_position = _book.global_position.clamp(air.position, air.end)
	_share(_copied, _copying, RESCUE_S)


## Up to where a wizard at the edge or a broom can reach it, until one of them does.
func _float(delta: float) -> void:
	if _book.holder != 0:
		_share(_copied, _copying, Grimoire.SAFE)
	elif _winch.get_load() == _book:
		rescue()
	elif _drift_s == Grimoire.LOST:
		_share(_copied, _copying, Grimoire.LOST)
		if (_game.cycle == 1 and _game.night == 1
				and not _economy.cosmetics_unlocked.has(BUCKET.id)):
			share_bucket()
			for guest: int in _crew.get_guests():
				share_bucket.rpc_id(guest)
	else:
		_book.global_position.y = move_toward(_book.global_position.y,
				_arena.get_prop_return_point().y + 0.12 * sin(_drift_s * 2.0), RISE_SPEED * delta)


## A new night has a blank book, back where the group found it, and every altar lit.
func _on_night_started() -> void:
	_crates.take_back(_book)
	_book.freeze = false
	_arena.place(_book, _home, BodySnapshot.Move.LAID_OUT)
	_channel_s = 0.0
	_share([], NO_ALTAR, Grimoire.SAFE)


func _share(copied: PackedInt32Array, copying: int, drift_s: float) -> void:
	share_book(copied, copying, drift_s)
	for guest: int in _crew.get_guests():
		share_book.rpc_id(guest, copied, copying, drift_s)


## Host to guest: what is in the book, what it is copying and how long it can be rescued.
@rpc("authority", "call_remote", "reliable")
func share_book(copied: PackedInt32Array, copying: int, drift_s: float) -> void:
	if copied.size() > _copied.size() and _copying != NO_ALTAR:
		_vfx.play_ring_glow_at(_book.global_position, 1.2)
	if drift_s > Grimoire.LOST and _drift_s <= Grimoire.LOST:
		_broom_sync.refuse(&"book_adrift")
	elif drift_s <= Grimoire.LOST and _drift_s > Grimoire.LOST:
		_vfx.play_ring_glow_at(_book.get_balloon_position(), 1.6)
	if drift_s == Grimoire.LOST:
		_broom_sync.refuse(&"book_lost")
	_copied = copied
	_copying = copying
	_drift_s = drift_s
	var spells: Array[SpellData] = []
	for altar: int in _copied:
		spells.append(_altars[altar].spell)
	_book.write(spells)
	_book.show_drift(_drift_s)
	_book.is_copying = _copying != NO_ALTAR
	for altar: int in _altars.size():
		_altars[altar].show_state(SpellAltar.State.DARK if _copied.has(altar)
				else SpellAltar.State.COPYING if altar == _copying
				else SpellAltar.State.LIT, _book)


## Host to guest: the group earned the hat.
@rpc("authority", "call_remote", "reliable")
func share_bucket() -> void:
	_economy.unlock_cosmetic(BUCKET.id)
	_hud.show_news(tr("O Grimório se perdeu. Conquista: %s") % tr(BUCKET.display_name))

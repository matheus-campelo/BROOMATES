class_name SpellSync
extends Node
## Who casts what, and how many charges the group has left (GDD 3.4, CONTRACTS 7.9). What
## is in the grimoire, and the torn pages equipped for the night, belong to the whole
## group; the rest after a cast is each wizard's own. The host counts both.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- GreyboxArena, WizardPlayer, WizardCrew, Broom, BroomSync, RescueSync
##       |- Crates > Grimoire; GrimoireSync, EnemySync
##       '- SpellSync (Node, after all of them)
##            |- SpellSight (aim_ring.tscn)
##            '- one SpellEffect for each spell

## A spell travels as its place in this list.
const SPELLS: Array[SpellData] = [
	preload("res://data/spells/telekinetic_push.tres"),
	preload("res://data/spells/swap.tres"),
	preload("res://data/spells/unstable_levitation.tres"),
	preload("res://data/spells/chaotic_magnet.tres"),
]

var _effects: Array[SpellEffect] = []
## By spell.
var _left: PackedInt32Array = []
## This player's: the spell in hand, and when the wizard can cast again.
var _chosen: int = 0
var _rested_at: float = 0.0
## Host only, by spell and by slot.
var _spent: PackedInt32Array = []
var _rested_at_by_slot: PackedFloat64Array = []

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _economy: EconomyManagerNode = get_node(^"/root/EconomyManager")
@onready var _arena: GreyboxArena = $"../GreyboxArena"
@onready var _noise: NoiseSystemNode = get_node(^"/root/NoiseSystem")
@onready var _vfx: VfxDirector = $"../VfxDirector"
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _enemies: EnemySync = $"../EnemySync"
@onready var _broom_sync: BroomSync = $"../BroomSync"
@onready var _book: Grimoire = $"../Crates/Grimoire"
@onready var _wizard: WizardPlayer = $"../WizardPlayer"
@onready var _input: PlayerInput = $"../WizardPlayer/PlayerInput"
@onready var _camera: Camera3D = $"../WizardPlayer/CameraRig/SpringArm3D/Camera3D"
@onready var _sight: AimRing = $SpellSight


func _ready() -> void:
	process_physics_priority = 5  # after GrimoireSync has written the book
	_sight.camera = _camera
	_left.resize(SPELLS.size())
	_spent.resize(SPELLS.size())
	_rested_at_by_slot.resize(NetworkManagerNode.MAX_PLAYERS)
	for spell: SpellData in SPELLS:
		var effect: SpellEffect = spell.scene_effect.instantiate() as SpellEffect
		add_child(effect)
		_effects.append(effect)
	if multiplayer.is_server():
		_crew.guest_entered.connect(func(guest: int) -> void: share_charges.rpc_id(guest, _left))
		(get_node(^"/root/GameManager") as GameManagerNode).night_started.connect(
				func(_night: int, _cycle: int) -> void: _spent.fill(0))


func _physics_process(_delta: float) -> void:
	if _net.state == NetworkManagerNode.OFFLINE:
		return
	if multiplayer.is_server():
		_count_charges()
	_choose()
	_take_aim()


func _count_charges() -> void:
	var left: PackedInt32Array = []
	for index: int in SPELLS.size():
		var spell: SpellData = SPELLS[index]
		var torn: int = _economy.pages.get(spell.id, 0) if _economy.equipped.has(spell.id) else 0
		var charges: int = mini(_book.copies_of(spell) + torn, spell.max_charges)
		left.append(maxi(charges - _spent[index], 0))
	if left == _left:
		return
	share_charges(left)
	for guest: int in _crew.get_guests():
		share_charges.rpc_id(guest, left)


## Host to guest: what the group can still cast tonight.
@rpc("authority", "call_remote", "reliable")
func share_charges(left: PackedInt32Array) -> void:
	_left = left
	var on_pages: Dictionary[SpellData, int] = {}
	for index: int in SPELLS.size():
		on_pages[SPELLS[index]] = left[index]
	_book.charges_left = on_pages


## Around the spells that still have a charge.
func _choose() -> void:
	var step: int = int(_input.spell_next_just_pressed) - int(_input.spell_prev_just_pressed)
	if _left[_chosen] == 0 and step == 0:
		step = 1
	if step == 0 or _left.count(0) == _left.size():
		return
	_chosen = posmod(_chosen + step, SPELLS.size())
	while _left[_chosen] == 0:
		_chosen = posmod(_chosen + step, SPELLS.size())


func _take_aim() -> void:
	var aim: Vector3 = -_camera.global_basis.z
	var is_ready: bool = _left[_chosen] > 0 and _can_cast(_wizard)
	var targets: Array[PhysicsBody3D] = []
	if is_ready:
		targets = _effects[_chosen].find(_wizard, aim)
	var is_on_me: bool = targets.has(_wizard)
	_sight.target = null if targets.is_empty() or is_on_me else targets[0]
	(_arena.prompts as CrewPrompts).spell_line = _words(is_on_me) if is_ready else ""
	if _input.cast_just_pressed:
		request_cast.rpc_id(NetworkManagerNode.HOST_ID, _chosen, aim)


func _words(is_on_me: bool) -> String:
	var spell: String = "%s%s ×%d" % [tr(SPELLS[_chosen].display_name),
			tr(" em você") if is_on_me else "", _left[_chosen]]
	var wait_s: float = _rested_at - RoomClock.real()
	var line: String = "[{cast_spell}] " + spell if wait_s <= 0.0 \
			else tr("%s em %d s") % [spell, ceili(wait_s)]
	return line if _left.count(0) == _left.size() - 1 else line + tr(" · [{spell_cycle_next}] outra magia")


func _can_cast(wizard: CharacterBody3D) -> bool:
	return _effects[0].is_on_its_own(wizard) and not bool(wizard.call(&"is_tumbled"))


## Any player to the host: my wizard casts this. aim is where its camera looks.
@rpc("any_peer", "call_local", "reliable")
func request_cast(spell: int, aim: Vector3) -> void:
	var peer_id: int = multiplayer.get_remote_sender_id()
	var caster: CharacterBody3D = _crew.wizard_of(peer_id) if multiplayer.is_server() else null
	if (caster == null or spell < 0 or spell >= SPELLS.size() or not aim.is_finite()
			or not _can_cast(caster)):
		return
	var slot: int = _crew.slot_of(caster)
	var way: Vector3 = aim.normalized()
	var targets: Array[PhysicsBody3D] = _effects[spell].find(caster, way)
	var denial: StringName = _why_not(spell, slot, targets)
	if denial != &"":
		_broom_sync.refuse.rpc_id(peer_id, denial)
		return
	_spent[spell] += 1
	_count_charges()  # at once: a friend may be casting the last one too
	_rested_at_by_slot[slot] = RoomClock.real() + SPELLS[spell].cooldown
	var who: int = _number_of(targets[0])
	var from: Vector3 = caster.global_position
	var to: Vector3 = _effects[spell].act(caster, way, targets)
	_noise.emit_noise(from, SPELLS[spell].noise_radius, SPELLS[spell].id)
	show_cast(spell, slot, from, to, who)
	for guest: int in _crew.get_guests():
		show_cast.rpc_id(guest, spell, slot, from, to, who)


func _why_not(spell: int, slot: int, targets: Array[PhysicsBody3D]) -> StringName:
	if _left[spell] <= 0:
		return &"spell_spent"
	if RoomClock.real() < _rested_at_by_slot[slot]:
		return &"spell_resting"
	return _effects[spell].why_nothing() if targets.is_empty() else &""


## How show_cast names what a spell hit: a wizard by its slot, an enemy by its number in
## EnemySync, after all the slots, and -1 for a crate.
func _number_of(body: PhysicsBody3D) -> int:
	if body is BaseEnemy:
		return NetworkManagerNode.MAX_PLAYERS + _enemies.number_of(body as BaseEnemy)
	return _crew.slot_of(body) if body is CharacterBody3D else -1


func _who_has(number: int) -> CharacterBody3D:
	if number >= NetworkManagerNode.MAX_PLAYERS:
		return _enemies.enemy_at(number - NetworkManagerNode.MAX_PLAYERS)
	return _crew.wizard_at(number)


## Host to guest: that wizard cast this from here to there. who is the first wizard or
## enemy it hit, as _number_of says it.
@rpc("authority", "call_remote", "reliable")
func show_cast(spell: int, slot: int, from: Vector3, to: Vector3, who: int) -> void:
	_effects[spell].show_cast(from, to, _who_has(who))
	var caster: CharacterBody3D = _crew.wizard_at(slot)
	if caster == null:
		return
	WizardCast.perform(caster, SPELLS[spell].id, _vfx.tuning)
	if caster == _wizard:
		_rested_at = RoomClock.real() + SPELLS[spell].cooldown
		if not to.is_equal_approx(from):
			_wizard.facing_yaw = atan2(from.x - to.x, from.z - to.z)
		if _vfx.camera_juice() != null:
			_vfx.camera_juice().kick_fov(3.0)

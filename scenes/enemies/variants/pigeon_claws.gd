class_name PigeonClaws
extends Marker3D
## What a pigeon has in its claws: a piece of loot, which only the host moves and everybody
## sees with the crates (CONTRACTS 7.5), or the hat or the beard of a wizard. Each computer
## has a loose hat of its own, so each one holds its own here, and the pigeon's snapshot only
## says whose it is (CONTRACTS 7.15). Whoever takes the thing out of the claws has it.
##
## Tree: Pigeon > Claws (Marker3D, group pigeon_claws)

const GROUP: StringName = &"pigeon_claws"
const SLOTS: Array[StringName] = [WizardCosmetics.SLOT_HAT, WizardCosmetics.SLOT_BEARD]
## Where it holds the thing: under itself in the air, and before its feet in the nest.
const IN_THE_AIR: Vector3 = Vector3(0.0, -0.2, 0.0)
const IN_THE_NEST: Vector3 = Vector3(0.0, 0.35, -0.6)
const SITS_MPS: float = 0.5
const BY_THE_NEST_M: float = 2.5
const SHIFT_MPS: float = 3.0
## 1/s: how fast the thing gets to where it is held.
const PULL: float = 12.0
const TOP_MPS: float = 20.0
## A push, a magnet or a wall that changes its speed by this much, or keeps it this far away,
## has it out of the claws.
const TORN_MPS: float = 4.0
const TORN_M: float = 1.5
## Not while it picks the thing up, off the floor.
const FIRM_S: float = 0.4

## Whose hat or beard it has: 1 and 2 are those of the wizard in slot 0, and so on. 0 is none.
var code: int = 0

var _held: RigidBody3D = null
## How fast the loot was sent along one tick ago.
var _sent: Vector3 = Vector3.ZERO
var _held_s: float = 0.0

@onready var _pigeon: BaseEnemy = get_parent() as BaseEnemy
@onready var _crew: WizardCrew = $"../../../WizardCrew"


func _ready() -> void:
	process_physics_priority = 4  # after EnemySync has moved a guest's pigeon


func _physics_process(delta: float) -> void:
	var sits: bool = (_pigeon.velocity.length() < SITS_MPS
			or _pigeon.global_position.distance_to(_pigeon.post) < BY_THE_NEST_M)
	position = position.move_toward(IN_THE_NEST if sits else IN_THE_AIR, SHIFT_MPS * delta)
	_held_s += delta
	if code > 0 and _held == null:
		_held = _piece_of(code)  # a guest may hear of the thief before it hears of the hat
	if not is_full():
		if _pigeon.multiplayer.is_server():
			_forget()
		return
	if _held is LootItem:
		_send(_held as LootItem)
	else:
		_held.freeze = true
		_held.global_position = _held.global_position.lerp(global_position, 1.0 - exp(-PULL * delta))


## Host only: loose hats and beards, and what glitters and a wizard already had in hands
## tonight. The rest of the island is not robbed before anybody gets there.
static func wants(body: RigidBody3D) -> bool:
	if body.freeze or body.is_queued_for_deletion():
		return false
	var loot: LootItem = body as LootItem
	return body is DetachedProp or (loot != null and loot.is_in_group(LootItem.GRABBABLE)
			and loot.data.is_shiny and loot.last_holder != 0)


## Host only.
func take(body: RigidBody3D) -> void:
	_held = body
	_sent = body.linear_velocity
	_held_s = 0.0
	code = _code_of(body)
	body.add_collision_exception_with(_pigeon)


## Host only, for whoever else would take the same thing.
func has(body: RigidBody3D) -> bool:
	return _held == body


## Host only for loot.
func is_full() -> bool:
	if not is_instance_valid(_held) or _held.is_queued_for_deletion():
		return false
	if _held is DetachedProp:
		return true
	return (_held.is_in_group(LootItem.GRABBABLE) and not _held.freeze
			and (_held_s < FIRM_S or _held.linear_velocity.distance_to(_sent) < TORN_MPS)
			and _held.global_position.distance_to(global_position) < TORN_M)


func let_go() -> void:
	if is_instance_valid(_held) and _held is DetachedProp:
		_held.freeze = false
		_held.linear_velocity = _pigeon.velocity
	_forget()


## Only on a guest's computer.
func hear(told: int) -> void:
	if told != code:
		let_go()
		code = told


func _forget() -> void:
	_held = null
	code = 0


func _send(loot: LootItem) -> void:
	_sent = _pigeon.velocity + ((global_position - loot.global_position) * PULL).limit_length(TOP_MPS)
	loot.soften()
	loot.sleeping = false
	loot.linear_velocity = _sent
	loot.angular_velocity = Vector3.ZERO


func _piece_of(told: int) -> DetachedProp:
	var wizard: CharacterBody3D = _crew.wizard_at((told - 1) / SLOTS.size())
	return null if wizard == null else _loose_of(wizard, SLOTS[(told - 1) % SLOTS.size()])


func _code_of(body: RigidBody3D) -> int:
	for wizard: Node in get_tree().get_nodes_in_group(&"players"):
		for slot: int in SLOTS.size():
			if _loose_of(wizard, SLOTS[slot]) == body:
				return _crew.slot_of(wizard) * SLOTS.size() + slot + 1
	return 0


static func _loose_of(wizard: Node, slot: StringName) -> DetachedProp:
	return (wizard.get_node(^"WizardCosmetics") as WizardCosmetics).loose_piece(slot)

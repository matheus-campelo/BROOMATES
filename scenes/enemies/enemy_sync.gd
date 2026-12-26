class_name EnemySync
extends Node
## The enemies of the night (GDD 5, CONTRACTS 7.15). The host adds, moves and removes them,
## and tells the others where all of them are, which is also how a guest learns of a new one
## or of one that is gone.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- WizardCrew; LootSync
##       |- Route > Island, GeneratedModules; PuzzleSync; TrapSync, all in the group enemy_ground
##       '- EnemySync (Node, after all of them)
##            |- Ground (NavigationRegion3D: what they can walk on, baked on the host only)
##            |- Air (FlightPath: the same for whoever flies)
##            '- BaseEnemy, one for each enemy

## An enemy travels with its place in this list, which has the order of Kind.
enum Kind { PLAIN, PIGEON, INSPECTOR, MANNEQUIN, RIFT_SHADOW }

const KINDS: Array[PackedScene] = [preload("res://scenes/enemies/base_enemy.tscn"),
		preload("res://scenes/enemies/variants/pigeon.tscn"),
		preload("res://scenes/enemies/variants/inspector.tscn"),
		preload("res://scenes/enemies/variants/mannequin.tscn"),
		preload("res://scenes/enemies/variants/rift_shadow.tscn")]

## By number, which no other enemy of this room ever gets again.
var _enemies: Dictionary[int, BaseEnemy] = {}
var _last_number: int = 0
## Host only: the seed of the island that Ground and Air were baked from.
var _ground_seed: int = 0
## On a guest's computer: the host's time of the newest news.
var _told_at: float = -1.0

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _route: Route = $"../Route"
@onready var _ground: NavigationRegion3D = $Ground
@onready var _air: FlightPath = $Air


func _ready() -> void:
	process_physics_priority = 3  # after WizardCrew has moved the clock on
	if multiplayer.is_server():
		($"../LootSync" as LootSync).stun_emitted.connect(_stun_around)
		(get_node(^"/root/GameManager") as GameManagerNode).phase_changed.connect(_send_off)


func _physics_process(delta: float) -> void:
	if _net.state == NetworkManagerNode.OFFLINE:
		return
	if not multiplayer.is_server():
		for enemy: BaseEnemy in _enemies.values():
			enemy.advance(_crew.get_clock(), delta)
	elif Engine.get_physics_frames() % WizardCrew.TICKS_PER_SEND == 0:
		_send_enemies()


## Host only. The place is its post.
func add(kind: int, place: Vector3) -> BaseEnemy:
	if _ground_seed != _route.island_builder.base_seed:
		_ground_seed = _route.island_builder.base_seed
		_ground.bake_navigation_mesh(false)
		_air.bake_navigation_mesh(false)
	_last_number += 1
	var enemy: BaseEnemy = _create(_last_number, kind, place)
	enemy.post = place
	return enemy


## Host only: none of them follows the group home, or waits for the next night.
func _send_off(phase: StringName) -> void:
	if phase != GameManagerNode.EXPEDITION:
		clear()


func clear() -> void:
	for number: int in _enemies.keys():
		_remove(number)


func number_of(enemy: BaseEnemy) -> int:
	return _enemies.find_key(enemy)


## Null while this computer has not heard of it.
func enemy_at(number: int) -> BaseEnemy:
	return _enemies.get(number)


func _create(number: int, kind: int, place: Vector3) -> BaseEnemy:
	var enemy: BaseEnemy = KINDS[kind].instantiate() as BaseEnemy
	enemy.kind = kind
	enemy.position = place
	add_child(enemy)
	_enemies[number] = enemy
	return enemy


func _remove(number: int) -> void:
	_enemies[number].queue_free()
	_enemies.erase(number)


func _stun_around(origin: Vector3, radius: float, seconds: float) -> void:
	for enemy: BaseEnemy in _enemies.values():
		if enemy.data.is_small and enemy.global_position.distance_to(origin) <= radius:
			enemy.stun(seconds)


func _send_enemies() -> void:
	var places: Dictionary[int, PackedByteArray] = {}
	for number: int in _enemies:
		places[number] = _enemies[number].to_bytes(_crew.get_clock())
	for guest: int in _crew.get_guests():
		share_enemies.rpc_id(guest, _crew.get_clock(), places)


## Host to guest: every enemy there is, by its number.
@rpc("authority", "call_remote", "unreliable")
func share_enemies(time: float, places: Dictionary[int, PackedByteArray]) -> void:
	if time <= _told_at:
		return  # older news that came late would bring back one that is gone
	_told_at = time
	for number: int in _enemies.keys():
		if not places.has(number):
			_remove(number)
	for number: int in places:
		var place: BodySnapshot = BodySnapshot.from_bytes(places[number])
		if place == null:
			continue
		if not _enemies.has(number):
			_create(number, BaseEnemy.kind_in(place.flags), place.position).follow_host()
		_enemies[number].receive(place, RoomClock.real())

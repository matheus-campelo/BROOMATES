class_name NightEnemies
extends Node3D
## Who waits on the island of the night (GDD 5.1, CONTRACTS 7.15). Every computer deals the
## nests of the pigeons to the same places, out of the number that also joins the island, and
## the host puts the enemies there, where EnemySync has them. More of them come when the broom
## leaves on a route that has them (RouteChoice), and the Rift Shadow when the raid clock ends.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- GreyboxArena; WizardCrew
##       |- Route > GeneratedModules > Marker3D in the groups nest_spots and mannequin_spots, and
##       |  SpellAltar
##       |- RouteChoice; EnemySync
##       '- NightEnemies (Node3D, after all of them) > pigeon_nest.tscn, one for each pigeon

const NEST: PackedScene = preload("res://scenes/enemies/variants/pigeon_nest.tscn")
const PIGEON: EnemyData = preload("res://data/enemies/pigeon.tres")
const INSPECTOR: EnemyData = preload("res://data/enemies/inspector.tres")
const MANNEQUIN: EnemyData = preload("res://data/enemies/mannequin.tres")
const NIGHTLY: Dictionary[EnemySync.Kind, EnemyData] = {EnemySync.Kind.PIGEON: PIGEON,
		EnemySync.Kind.INSPECTOR: INSPECTOR, EnemySync.Kind.MANNEQUIN: MANNEQUIN}
## Over the floor of its room. A push from the floor gets there, and whoever climbs on
## something. The other places for a nest are on the roofs, where only the broom gets to.
const HIGHEST_NEST_M: float = 3.0
const BEFORE_AN_ALTAR: Vector3 = Vector3(0.0, 0.05, 1.8)
const CAUGHT_MPS: float = 3.0

## Host only: how many of each this night has already had.
var _called: Dictionary[EnemySync.Kind, int] = {}

@onready var _arena: GreyboxArena = $"../GreyboxArena"
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _routes: RouteChoice = $"../RouteChoice"
@onready var _enemies: EnemySync = $"../EnemySync"
@onready var _builder: IslandBuilder = ($"../Route" as Route).island_builder


func _ready() -> void:
	var game: GameManagerNode = get_node(^"/root/GameManager") as GameManagerNode
	_deal_nests()
	# RouteChoice tells of every phase after Route has moved the places, and before island_changed.
	_routes.tonight_changed.connect(_deal_nests)
	if multiplayer.is_server():
		_routes.tonight_changed.connect(_call_in)
		game.island_changed.connect(_begin)  # after EnemySync has sent the last ones off
		game.storm_expired.connect(_let_shadow_in)
		_begin()


func _count_of(kind: EnemySync.Kind) -> int:
	var more: Dictionary[EnemySync.Kind, int] = {
		EnemySync.Kind.PIGEON: _routes.tonight.pigeon_flock_bonus,
		EnemySync.Kind.INSPECTOR: _routes.tonight.extra_inspectors,
		EnemySync.Kind.MANNEQUIN: _routes.tonight.extra_mannequins}
	return NIGHTLY[kind].per_night + more[kind]


func _deal_nests() -> void:
	while get_child_count() > _count_of(EnemySync.Kind.PIGEON):
		get_child(-1).free()
	while get_child_count() < _count_of(EnemySync.Kind.PIGEON):
		var nest: Node3D = NEST.instantiate() as Node3D
		MeshMerge.merge(nest, [], EnemyVisual.SHOW_M)
		add_child(nest)
	var spots: Array[Node3D] = _spots_of(PIGEON).filter(func(spot: Node3D) -> bool:
		return spot.position.y <= HIGHEST_NEST_M)
	for index: int in get_child_count():
		(get_child(index) as Node3D).global_transform = spots[index].global_transform


func _begin() -> void:
	_called.clear()
	_call_in()


## Whoever is missing, each in a place of its own.
func _call_in() -> void:
	for kind: EnemySync.Kind in NIGHTLY:
		var spots: Array[Node3D] = _spots_of(NIGHTLY[kind])
		for index: int in range(_called.get(kind, 0), _count_of(kind)):
			_put(kind, index, spots)
		_called[kind] = maxi(_called.get(kind, 0), _count_of(kind))


func _put(kind: EnemySync.Kind, index: int, spots: Array[Node3D]) -> void:
	match kind:
		EnemySync.Kind.PIGEON:
			_enemies.add(kind, (get_child(index) as Node3D).global_position)
		EnemySync.Kind.INSPECTOR:
			_enemies.add(kind, spots[index].global_transform * BEFORE_AN_ALTAR)
		EnemySync.Kind.MANNEQUIN:
			_enemies.add(kind, spots[index].global_position).rotation.y = spots[index].global_rotation.y


## In the module that is farthest from whoever is nearest to it.
func _let_shadow_in() -> void:
	var farthest: Vector3 = Vector3.ZERO
	var most_m: float = -1.0
	for module: Node3D in _builder.built_modules:
		var free_m: float = INF
		for wizard: Node3D in get_tree().get_nodes_in_group(&"players"):
			free_m = minf(free_m, wizard.global_position.distance_to(module.global_position))
		if free_m > most_m:
			most_m = free_m
			farthest = module.global_position
	(_enemies.add(EnemySync.Kind.RIFT_SHADOW, farthest) as RiftShadow).caught.connect(_send_to_broom)


## It keeps nobody: they lie beside the broom, without their hat and what they held.
func _send_to_broom(wizard: CharacterBody3D) -> void:
	SpellEffect.knock_over(wizard, Vector3.UP * CAUGHT_MPS)
	_arena.place(wizard, _arena.get_spawn_point(_crew.slot_of(wizard)),
			GreyboxArena.Move.RESCUED)


## Not the ones in the parking lot, where the group lands. The same order on every computer.
func _spots_of(data: EnemyData) -> Array[Node3D]:
	var spots: Array[Node] = get_tree().get_nodes_in_group(data.spots).filter(_builder.is_ancestor_of)
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = _builder.base_seed
	IslandLayout.shuffle(spots, dice)
	var places: Array[Node3D] = []
	places.assign(spots)
	return places

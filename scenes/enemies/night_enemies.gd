class_name NightEnemies
extends Node3D
## Who waits on the island of the night (GDD 5.1, CONTRACTS 7.15). Every computer deals the
## nests of the pigeons to the same places, out of the number that also joins the island, and
## the host puts the enemies there, where EnemySync has them. When the raid clock ends, it lets
## the Rift Shadow in too.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- GreyboxArena; WizardCrew
##       |- Route > GeneratedModules > Marker3D in the groups nest_spots and mannequin_spots, and
##       |  SpellAltar
##       |- EnemySync
##       '- NightEnemies (Node3D, after all of them) > pigeon_nest.tscn, one for each pigeon

const NEST: PackedScene = preload("res://scenes/enemies/variants/pigeon_nest.tscn")
const PIGEON: EnemyData = preload("res://data/enemies/pigeon.tres")
const INSPECTOR: EnemyData = preload("res://data/enemies/inspector.tres")
const MANNEQUIN: EnemyData = preload("res://data/enemies/mannequin.tres")
## Over the floor of its room. A push from the floor gets there, and whoever climbs on
## something. The other places for a nest are on the roofs, where only the broom gets to.
const HIGHEST_NEST_M: float = 3.0
const BEFORE_AN_ALTAR: Vector3 = Vector3(0.0, 0.05, 1.8)
const CAUGHT_MPS: float = 3.0

@onready var _arena: GreyboxArena = $"../GreyboxArena"
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _enemies: EnemySync = $"../EnemySync"
@onready var _builder: IslandBuilder = ($"../Route" as Route).island_builder


func _ready() -> void:
	var game: GameManagerNode = get_node(^"/root/GameManager") as GameManagerNode
	_deal_nests()
	# After Route, which moves the places by then, and before night_started.
	game.phase_changed.connect(_deal_nests.unbind(1))
	if multiplayer.is_server():
		game.night_started.connect(_call_in.unbind(2))  # after EnemySync has sent the last ones off
		game.storm_expired.connect(_let_shadow_in)
		_call_in()


func _deal_nests() -> void:
	while get_child_count() < PIGEON.per_night:
		var nest: Node3D = NEST.instantiate() as Node3D
		MeshMerge.merge(nest, [], EnemyVisual.SHOW_M)
		add_child(nest)
	var spots: Array[Node3D] = _spots_of(PIGEON).filter(func(spot: Node3D) -> bool:
		return spot.position.y <= HIGHEST_NEST_M)
	for index: int in get_child_count():
		(get_child(index) as Node3D).global_transform = spots[index].global_transform


func _call_in() -> void:
	for nest: Node in get_children():
		_enemies.add(EnemySync.Kind.PIGEON, (nest as Node3D).global_position)
	var altars: Array[Node3D] = _spots_of(INSPECTOR)
	for index: int in INSPECTOR.per_night:
		_enemies.add(EnemySync.Kind.INSPECTOR, altars[index].global_transform * BEFORE_AN_ALTAR)
	var windows: Array[Node3D] = _spots_of(MANNEQUIN)
	for index: int in MANNEQUIN.per_night:
		_enemies.add(EnemySync.Kind.MANNEQUIN, windows[index].global_position).rotation.y = \
				windows[index].global_rotation.y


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
	_arena.place_wizard(wizard, _arena.get_spawn_point(_crew.slot_of(wizard)))


## Not the ones in the parking lot, where the group lands. The same order on every computer.
func _spots_of(data: EnemyData) -> Array[Node3D]:
	var spots: Array[Node] = get_tree().get_nodes_in_group(data.spots).filter(_builder.is_ancestor_of)
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = _builder.base_seed
	IslandLayout.shuffle(spots, dice)
	var places: Array[Node3D] = []
	places.assign(spots)
	return places

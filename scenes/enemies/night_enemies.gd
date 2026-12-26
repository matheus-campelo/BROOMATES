class_name NightEnemies
extends Node3D
## Who waits on the island of the night (GDD 5.1, CONTRACTS 7.15). Every computer deals the
## nests of the pigeons to the same places, out of the number that also joins the island, and
## the host puts the enemies there, where EnemySync has them.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- Route > GeneratedModules > Marker3D in the group nest_spots, and SpellAltar
##       |- EnemySync
##       '- NightEnemies (Node3D, after both) > pigeon_nest.tscn, one for each pigeon

const NEST: PackedScene = preload("res://scenes/enemies/variants/pigeon_nest.tscn")
const PIGEON: EnemyData = preload("res://data/enemies/pigeon.tres")
const INSPECTOR: EnemyData = preload("res://data/enemies/inspector.tres")
## Over the floor of its room. A push from the floor gets there, and whoever climbs on
## something. The other places for a nest are on the roofs, where only the broom gets to.
const HIGHEST_NEST_M: float = 3.0
const BEFORE_AN_ALTAR: Vector3 = Vector3(0.0, 0.05, 1.8)

@onready var _enemies: EnemySync = $"../EnemySync"
@onready var _builder: IslandBuilder = ($"../Route" as Route).island_builder


func _ready() -> void:
	var game: GameManagerNode = get_node(^"/root/GameManager") as GameManagerNode
	_deal_nests()
	# After Route, which moves the places by then, and before night_started.
	game.phase_changed.connect(_deal_nests.unbind(1))
	if multiplayer.is_server():
		game.night_started.connect(_call_in.unbind(2))  # after EnemySync has sent the last ones off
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


## Not the ones in the parking lot, where the group lands. The same order on every computer.
func _spots_of(data: EnemyData) -> Array[Node3D]:
	var spots: Array[Node] = get_tree().get_nodes_in_group(data.spots).filter(_builder.is_ancestor_of)
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = _builder.base_seed
	IslandLayout.shuffle(spots, dice)
	var places: Array[Node3D] = []
	places.assign(spots)
	return places

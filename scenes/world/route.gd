class_name Route
extends Node3D
## The way from the home pad to the island: puts the island where the data says, hangs
## the rings that show the way, lit one after the other, and scatters rocks and clouds
## beside it, which is how anybody up there sees how fast the broom goes.
##
## Tree: OnlineWorld > Route (Node3D, on the pad at home)
##       |- Island (Haven: the first module, whose origin is its own pad)
##       |- GeneratedModules (IslandBuilder: modules 02-10, joined anew every night)
##       |- Rings (RingSequence, made here) > Ring1..N (route_ring.tscn) > Visual > Light
##       |- GalleryPortal (only when NetworkManager.local_training is true)
##       '- Rocks and clouds (sky_rock.tscn and menu_cloud.tscn, made here)

## RingSequence listens to its parent.
signal ring_passed(ring_index: int, body: Node3D)

const RING_SCENE: PackedScene = preload("res://scenes/world/route_ring.tscn")
const ROCK_SCENE: PackedScene = preload("res://scenes/world/sky_rock.tscn")
const CLOUD_SCENE: PackedScene = preload("res://scenes/main/menu_cloud.tscn")
const GALLERY_PORTAL_SCENE: PackedScene = preload("res://scenes/world/gallery_portal.tscn")
## Against the yard's wall and turned to the pad: nearer, it hides the village from who arrives.
const GALLERY_PORTAL_PLACE: Transform3D = Transform3D(Basis(Vector3.UP, 2.1), Vector3(-11.5, 0.0, 5.3))
const SCENERY_EVERY_M: float = 24.0
const RING_TURN_RAD_PER_S: float = 1.2
## Nothing up here can be hit, so it stays where no broom goes: outside the reach of
## the trip, or far below it.
const ASIDE_M: float = 48.0
const BELOW_M: float = 26.0

@export var data: RouteData

var island_builder: IslandBuilder = null
var _rings: RingSequence = RingSequence.new()

@onready var island: Haven = $Island
@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _game: GameManagerNode = get_node(^"/root/GameManager")


func _ready() -> void:
	island.position = data.island_offset()
	island_builder = IslandBuilder.new()
	island_builder.name = &"GeneratedModules"
	add_child(island_builder)
	island_builder.build(island, _seed_of_tonight())
	# On the host this comes before island_changed, which lays the loot on the island.
	_game.phase_changed.connect(func(_phase: StringName) -> void:
		island_builder.arrange(_seed_of_tonight()))
	if IslandLayout.is_local_training(_net):
		var portal: Node3D = GALLERY_PORTAL_SCENE.instantiate() as Node3D
		portal.name = &"GalleryPortal"
		portal.transform = GALLERY_PORTAL_PLACE
		add_child(portal)
	_rings.name = &"Rings"
	for offset: Vector3 in data.ring_offsets():
		var ring: Area3D = RING_SCENE.instantiate() as Area3D
		ring.position = offset
		ring.body_entered.connect(_on_ring_entered.bind(_rings.get_child_count()))
		_rings.add_child(ring)
		# Out of its Area3D, which MeshMerge leaves alone, the frame joins the rocks and clouds.
		var frame: Node3D = ring.get_node(^"Visual/Frame") as Node3D
		frame.get_parent().remove_child(frame)
		frame.owner = null
		frame.position = offset
		add_child(frame)
	add_child(_rings)
	_scatter_scenery()
	MeshMerge.merge(self)


## The wind only turns in the ring that comes next: it stands out from far without a color.
func _process(delta: float) -> void:
	var next: int = _rings.get_next_ring_index()
	if next >= 0:
		(_rings.get_child(next).get_node(^"Visual/Light") as Node3D).rotate_z(RING_TURN_RAD_PER_S * delta)


## A new crossing. Going home, the first ring is the one by the island.
func light_rings(homeward: bool) -> void:
	_rings.reset(homeward)


func _seed_of_tonight() -> int:
	return (IslandLayout.seed_of_day(_game.daily) if _game.daily > 0
			else IslandLayout.seed_of_night(_net.world_seed, _game.nights))


func _on_ring_entered(body: Node3D, index: int) -> void:
	if body.is_in_group(&"broom"):
		ring_passed.emit(index, body)


func _scatter_scenery() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 42  # the same sky on every computer
	for index: int in int(data.distance_m / SCENERY_EVERY_M):
		var side: float = 1.0 if index % 2 == 0 else -1.0
		var ahead: Vector3 = Vector3(0.0, 0.0, -SCENERY_EVERY_M * index)
		_put(ROCK_SCENE, dice, dice.randf_range(2.0, 5.0), ahead + Vector3(
				side * dice.randf_range(ASIDE_M, ASIDE_M + 25.0), dice.randf_range(-16.0, 12.0), 0.0))
		_put(CLOUD_SCENE, dice, dice.randf_range(4.0, 8.0), ahead + Vector3(
				-side * dice.randf_range(ASIDE_M + 12.0, ASIDE_M + 60.0), dice.randf_range(-10.0, 26.0), 0.0))
		_put(CLOUD_SCENE, dice, dice.randf_range(4.0, 7.0), ahead + Vector3(
				dice.randf_range(-ASIDE_M, ASIDE_M), -dice.randf_range(BELOW_M, BELOW_M + 14.0), 0.0))


func _put(scene: PackedScene, dice: RandomNumberGenerator, size: float, at: Vector3) -> void:
	var piece: Node3D = scene.instantiate() as Node3D
	piece.transform = Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * size), at)
	add_child(piece)

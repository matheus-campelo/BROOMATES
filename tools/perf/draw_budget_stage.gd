class_name DrawBudgetStage
extends RefCounted
## Stages the views the draw call gate counts in the real online world (online_world.tscn):
## the home landing pad from two angles, and the generated island from an orbit above it.
## The night is the one BROO-102 measured: seed 77, four dressed wizards, four carts and the
## 13 pieces of the open cold room route.

const SEED: int = 77
const HATS: Array[String] = ["traffic_cone", "chef_hat", "top_hat", "leaky_bucket"]
const BEARDS: Array[String] = ["curled_moustache", "short_braid", "curled_moustache", "short_braid"]
const LOOT_KINDS: Array[int] = [9, 8, 7, 3, 2, 1, 0, 3, 2, 1]
const CART_COUNT: int = 4
const ORBIT_RADIUS_MIN_M: float = 20.0
const ORBIT_HEIGHT_FACTOR: float = 0.9
const GROUND_EYE_M: float = 14.0
const GROUND_HEIGHT_M: float = 2.6

## One home view: where the pad is and how its wizards, carts and loot are turned.
class HomeLayout:
	extends RefCounted
	var name: StringName
	var origin: Vector3
	var turn: float
	var wizard_ahead: float
	var visual_yaw: float
	var cart_x: Array[float]
	var cart_ahead: float
	var pitch: float

	func _init(view: StringName, at: Vector3, angle: float, wizard_z: float,
			facing: float, carts: Array[float], carts_z: float, look_down: float) -> void:
		name = view
		origin = at
		turn = angle
		wizard_ahead = wizard_z
		visual_yaw = facing
		cart_x = carts
		cart_ahead = carts_z
		pitch = look_down

	## Where a point `ahead` metres in front of the pad, `x` to the side, `y` up, lands.
	func at_pad(x: float, y: float, ahead: float) -> Vector3:
		return origin + Vector3(x, y, -ahead).rotated(Vector3.UP, turn)


const PAD_VIEW: StringName = &"home_pad"
const ANGLED_VIEW: StringName = &"home_angled"
const ISLAND_VIEW: StringName = &"island_orbit"

var _world: Node3D
var _loot: LootSync
var _crew: WizardCrew
var _arena: GreyboxArena
var _broom: Broom
var _wardrobe: Wardrobe
var _route: Route
var _choice: RouteChoice
var _looks: Dictionary[int, Dictionary] = {}
var players: Array[Node3D] = []
var carts: Array[Node] = []


func _init(world: Node3D) -> void:
	_world = world
	_loot = world.get_node(^"LootSync") as LootSync
	_crew = world.get_node(^"WizardCrew") as WizardCrew
	_arena = world.get_node(^"GreyboxArena") as GreyboxArena
	_broom = world.get_node(^"Broom") as Broom
	_wardrobe = world.get_node(^"Wardrobe") as Wardrobe
	_route = world.get_node(^"Route") as Route
	_choice = world.get_node(^"RouteChoice") as RouteChoice


static func home_layouts() -> Array[HomeLayout]:
	var pad: HomeLayout = HomeLayout.new(PAD_VIEW, Vector3(-1.25, 0.0, 12.0), 0.0, 5.4, PI,
			[-5.0, -3.7, 3.6, 4.9], 5.6, -15.0)
	var angled: HomeLayout = HomeLayout.new(ANGLED_VIEW, Vector3(0.0, 0.0, 12.0), -PI / 8.0, 5.0,
			PI - PI / 8.0, [-3.3, -1.1, 1.1, 3.3], 7.1, -20.0)
	return [pad, angled]


## The night: loot laid on the route, the trip made and come home, the group gathered.
func load_night(game: GameManagerNode) -> void:
	var pieces: Array[ItemData] = []
	for index: int in LOOT_KINDS:
		pieces.append(NightPool.KINDS[index])
	_loot.lay_out(pieces)
	_loot._dice.seed = SEED
	NightRoutes.pick(_choice, game.cycle, [&"open_cold_room"])
	game.depart()
	game.come_home()
	players = [_world.get_node(^"WizardPlayer") as Node3D]
	for slot: int in [1, 2, 3]:
		var remote: RemoteWizard = _crew._add_remote(slot)
		var snap: BodySnapshot = BodySnapshot.new()
		snap.flags = RemoteWizard.Flag.GROUNDED
		remote.wake_up(slot + 1, snap)
		players.append(remote)
	for slot: int in CART_COUNT:
		_looks[slot] = {&"hat": StringName(HATS[slot]), &"beard": StringName(BEARDS[slot])}
	_broom.set_group_size(4)
	carts = _world.get_tree().get_nodes_in_group(&"carts")


## Puts the group and the loot on a home pad and turns them toward the camera.
func place_home(layout: HomeLayout) -> void:
	_dress()
	for slot: int in players.size():
		var wizard: Node3D = players[slot]
		wizard.global_position = layout.at_pad(-2.4 + 1.6 * slot, 0.01, layout.wizard_ahead)
		(wizard.get_node(^"VisualRoot") as Node3D).rotation.y = layout.visual_yaw
	for i: int in carts.size():
		_arena.place(carts[i] as PhysicsBody3D, layout.at_pad(layout.cart_x[i], 0.55, layout.cart_ahead),
				BodySnapshot.Move.LAID_OUT)
	for i: int in _loot.loot.size():
		_arena.place(_loot.loot[i], layout.at_pad((i % 7 - 3) * 0.83, 0.35, 3.8 - 0.85 * (i / 7)),
				BodySnapshot.Move.LAID_OUT)


## The group on the generated island's middle, in a row on the walkway's ground level.
func place_island_group() -> Vector3:
	var middle: Vector3 = island_centre()
	var centre: Vector3 = Vector3(middle.x, _route.island_builder.global_position.y + 0.01, middle.z)
	for slot: int in players.size():
		var wizard: Node3D = players[slot]
		wizard.global_position = centre + Vector3(-2.4 + 1.6 * slot, 0.0, 0.0)
		(wizard.get_node(^"VisualRoot") as Node3D).rotation.y = PI
	return centre


## Middle of the generated island: the modules 02-10 that the night joins, not the home pad.
func island_centre() -> Vector3:
	var builder: IslandBuilder = _route.island_builder
	var centre: Vector3 = Vector3.ZERO
	for module: Node3D in builder.built_modules:
		centre += module.global_position
	return centre / float(builder.built_modules.size())


## How far the farthest module stands from the middle: the orbit keeps all of them in view.
func island_radius(centre: Vector3) -> float:
	var radius: float = 0.0
	for module: Node3D in _route.island_builder.built_modules:
		radius = maxf(radius, module.global_position.distance_to(centre))
	return maxf(ORBIT_RADIUS_MIN_M, radius)


## Wizards hats and beards back on, after a view that took them off.
func _dress() -> void:
	_wardrobe.share_looks(_looks, Wardrobe.NOBODY)


## Takes every cosmetic off the group, the bare heads a view can also show.
func undress() -> void:
	for player: Node3D in players:
		var visual: WizardVisual = player.get_node(^"VisualRoot")
		visual.wear(&"hat", null)
		visual.wear(&"beard", null)

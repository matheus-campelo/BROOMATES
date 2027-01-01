class_name LootSync
extends Node
## The loot of the night (GDD 3.3, 3.5): each night the host draws what there is, whole and
## somewhere else on the island, and every computer shows what a hit cost. When the broom
## leaves, the route may change their price and add pieces in the cold room (RouteChoice). Who
## holds an item and where it is belong to CrateSync, and what it is travels there too
## (CONTRACTS 7.5). The shopping carts are not loot, but each night they too are back in their
## places.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- GreyboxArena, VfxDirector
##       |- Crates > LootItem, as many as NightPool.MOST and a route may lay out, then the
##       |  ones that SkyChests hangs on the way; shopping_cart.tscn in the group carts;
##       |  CrateSync
##       |- Route > Island > Marker3D in the group loot_spots, one for each of those, and one
##       |  in the group locked_spots behind each PowerDoor; cart_spots, one for each cart
##       |- RouteChoice, which is ready later
##       '- LootSync (Node, after all the others)

## Host only: whoever is this close hears this item. It goes on to NoiseSystem.
signal noise_emitted(origin: Vector3, radius: float, source_tag: StringName)
## Host only: small enemies in there stop for that long (EnemySync).
signal stun_emitted(origin: Vector3, radius: float, seconds: float)

const SPOTS: StringName = &"loot_spots"
const LOCKED_SPOTS: StringName = &"locked_spots"
const COLD_ROOMS: StringName = &"cold_rooms"
const CARTS: StringName = &"carts"
const CART_SPOTS: StringName = &"cart_spots"
const GENERATOR: ItemData = preload("res://data/items/portable_generator.tres")
const LOST_VALUE: PackedScene = preload("res://scenes/vfx/lost_value.tscn")

var loot: Array[LootItem] = []

var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
## Host only: the spots that this night has left, and how many pieces the route added.
var _free_spots: Array[Node] = []
var _added: int = 0

@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _arena: GreyboxArena = $"../GreyboxArena"
@onready var _vfx: VfxDirector = $"../VfxDirector"
@onready var _crates: CrateSync = $"../CrateSync"
@onready var _route: Route = $"../Route"
@onready var _routes: RouteChoice = $"../RouteChoice"


func _ready() -> void:
	loot.assign($"../Crates".get_children().filter(
			func(crate: Node) -> bool: return crate is LootItem))
	for item: LootItem in loot:
		item.chipped.connect(_show_loss.bind(item))
	_routes.tonight_changed.connect(_follow_route)
	if multiplayer.is_server():
		noise_emitted.connect((get_node(^"/root/NoiseSystem") as NoiseSystemNode).emit_noise)
		for item: LootItem in loot:
			item.noise_made.connect(func(radius_m: float) -> void:
				noise_emitted.emit(item.global_position, radius_m, item.data.id))
			item.stunned.connect(func(radius_m: float, seconds: float) -> void:
				stun_emitted.emit(item.global_position, radius_m, seconds))
		(get_node(^"/root/GameManager") as GameManagerNode).island_changed.connect(_lay_out)
		_lay_out()


## Each island has its own pieces in its own places: those of the Daily Expedition are the same
## for everybody, and those of the group are still there after a look at it.
func _lay_out() -> void:
	_dice.seed = _route.island_builder.base_seed
	lay_out(NightPool.draw(_dice))
	_park_carts()


## Host only: the last night's pieces, sold or not, become these from wherever they are.
func lay_out(pieces: Array[ItemData]) -> void:
	var spots: Array[Node] = get_tree().get_nodes_in_group(SPOTS)
	IslandLayout.shuffle(spots, _dice)
	_free_spots = spots.slice(pieces.size())
	_added = 0
	var locked: int = _find_locked(pieces)
	if locked >= 0:
		_free_spots.append(spots[locked])
	_reward_risk(pieces, spots, locked)
	for index: int in loot.size():
		if index >= pieces.size():
			_lay(loot[index], null, null)
			continue
		_lay(loot[index], pieces[index], get_tree().get_first_node_in_group(LOCKED_SPOTS)
				if index == locked else spots[index])


## The best piece that is not behind the door trades places with the one in the riskiest room.
func _reward_risk(pieces: Array[ItemData], spots: Array[Node], locked: int) -> void:
	var best: int = -1
	var riskiest: int = -1
	for index: int in pieces.size():
		if index == locked:
			continue
		if best < 0 or pieces[index].base_value > pieces[best].base_value:
			best = index
		if riskiest < 0 or _risk_of(spots[index]) > _risk_of(spots[riskiest]):
			riskiest = index
	if best >= 0:
		var place: Node = spots[best]
		spots[best] = spots[riskiest]
		spots[riskiest] = place


func _risk_of(spot: Node) -> int:
	return EconomyManagerNode.DATA.place_risk.get(
			StringName(spot.owner.scene_file_path.get_file().get_basename()), 1)


func _lay(item: LootItem, piece: ItemData, spot: Node) -> void:
	_crates.take_back(item)
	item.mend()
	item.dress(piece)
	if piece != null:
		_arena.place(item, (spot as Node3D).global_position, BodySnapshot.Move.LAID_OUT)


func _follow_route() -> void:
	for item: LootItem in loot:
		item.route = _routes.tonight
	if multiplayer.is_server() and _added < _routes.tonight.extra_loot:
		_add(_routes.tonight.extra_loot - _added)


## In the cold room, or somewhere else once its spots are taken. Not a generator: the night's
## best piece is already behind the door that it opens, or there is nothing there.
func _add(count: int) -> void:
	var rooms: Array[Node] = get_tree().get_nodes_in_group(COLD_ROOMS)
	var is_cold: Callable = func(spot: Node) -> bool:
		return rooms.any(func(room: Node) -> bool: return room.is_ancestor_of(spot))
	var spots: Array[Node] = _free_spots.filter(is_cold)
	spots.append_array(_free_spots.filter(func(spot: Node) -> bool: return not is_cold.call(spot)))
	var there: Array[ItemData] = [GENERATOR]
	there.append_array(loot.map(func(item: LootItem) -> ItemData: return item.data))
	var bare: Array[LootItem] = loot.filter(func(item: LootItem) -> bool: return item.data == null)
	for piece: ItemData in NightPool.more(count, there, _dice):
		_lay(bare.pop_back(), piece, spots.pop_front())
	_added += count


func _park_carts() -> void:
	var carts: Array[Node] = get_tree().get_nodes_in_group(CARTS)
	var spots: Array[Node] = get_tree().get_nodes_in_group(CART_SPOTS)
	for index: int in mini(carts.size(), spots.size()):
		var cart: SharedCrate = carts[index] as SharedCrate
		var spot: Marker3D = spots[index] as Marker3D
		_crates.take_back(cart)
		_arena.place(cart, spot.global_position, BodySnapshot.Move.LAID_OUT, spot.global_basis)


## The most valuable piece waits behind the door that only a generator opens, on the nights
## that have one. -1 for none.
func _find_locked(pieces: Array[ItemData]) -> int:
	if not GENERATOR in pieces or get_tree().get_first_node_in_group(LOCKED_SPOTS) == null:
		return -1
	var best: int = -1
	for index: int in pieces.size():
		if pieces[index] != GENERATOR and (best < 0
				or pieces[index].base_value > pieces[best].base_value):
			best = index
	return best


func _show_loss(coins: int, item: LootItem) -> void:
	(_vfx.spawn(LOST_VALUE, item.global_position) as LostValue).show_coins(coins)
	_audio.play_at(&"fragile_impact", item.global_position)

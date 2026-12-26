class_name Crossing
extends Node3D
## What the way to the island does to the broom (GDD 4.3): a ring pushes whoever goes
## straight through it, debris is in the way of whoever strays, clouds blow across after a
## breath that everybody sees and hears, and chests hang from balloons for the winch. Every
## computer lays out the same out of the night's number and runs it on the same clock, and
## only the host pushes, always from outside: what the players press means the same.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- Broom, VfxDirector
##       |- Route > Rings; TrapSync, whose clock this shares; LootSync
##       |- Crossing (Node3D, after all of them, over the Route)
##       |  |- DebrisField, SkyChests, EdgeGusts
##       |  '- Gust, gust_count of them, made here
##       '- RouteChoice, whose gale blows harder and also at the edges of the island

const GUST: PackedScene = preload("res://scenes/world/gust.tscn")
## The tail wind of a ring: how far behind the broom it begins, and how loud it is.
const BEHIND_M: float = 5.0
const RING_LOUD: float = 0.8
const RING_PITCH: float = 1.35
## No push takes a broom this far from its ring: it was brought back home, and starts anew.
const PUSH_ENDS_M: float = 30.0

var _laid_seed: int = 0
var _layout: CrossingLayout = null
var _gusts: Array[Gust] = []
var _push_from: Vector3 = Vector3.ZERO
var _push_way: Vector3 = Vector3.ZERO
var _push_left_s: float = 0.0
var _tail_wind: FanGust = FanGust.new()

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _game: GameManagerNode = get_node(^"/root/GameManager")
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _broom: Broom = $"../Broom"
@onready var _route: Route = $"../Route"
@onready var _traps: TrapSync = $"../TrapSync"
@onready var _debris: DebrisField = $DebrisField
@onready var _chests: SkyChests = $SkyChests
@onready var _edges: EdgeGusts = $EdgeGusts
@onready var _routes: RouteChoice = $"../RouteChoice"


func _ready() -> void:
	global_transform = _route.global_transform
	for index: int in _route.data.gust_count:
		var gust: Gust = GUST.instantiate() as Gust
		gust.data = _route.data
		add_child(gust)
		_gusts.append(gust)
	_tail_wind.mouth_m = 1.6
	_tail_wind.reach_m = 14.0
	add_child(_tail_wind)
	_route.ring_passed.connect(_on_ring_passed)
	_game.phase_changed.connect(_lay.unbind(1))
	_lay()
	_routes.tonight_changed.connect(_follow_route)
	_follow_route()
	if multiplayer.is_server():
		# After LootSync, which has emptied the last night's chests by then.
		_game.night_started.connect(_hang_chests.unbind(2))
		_hang_chests()


func _physics_process(delta: float) -> void:
	if _net.state == NetworkManagerNode.OFFLINE:
		return
	_debris.turn(_traps.beat_s * deg_to_rad(_route.data.debris_turn_deg_s))
	for index: int in _gusts.size():
		_gusts[index].run(_traps.beat_s
				+ _route.data.gust_cycle_s() * index / _gusts.size())
	_edges.run(_traps.beat_s)
	_push_left_s = maxf(_push_left_s - delta, 0.0)
	if _broom.is_anchored() or _push_from.distance_to(_broom.global_position) > PUSH_ENDS_M:
		_push_left_s = 0.0
	_tail_wind.set_blowing(_push_left_s > 0.0)
	if _push_left_s > 0.0:
		_tail_wind.look_at_from_position(
				_broom.global_position - _push_way * BEHIND_M, _broom.global_position)
	if multiplayer.is_server() and not _broom.is_anchored():
		_broom.apply_central_force(_accel() * _broom.mass)


## m/s2: the wind of every cloud, less what this broom resists, and the ring's push.
func _accel() -> Vector3:
	var wind: Vector3 = Vector3.ZERO
	for gust: Gust in _gusts + _edges.gusts:
		wind += gust.wind_at(_broom.global_position)
	wind *= 1.0 - _broom.data.wind_resistance
	return wind + _push_way * _route.data.ring_push * float(_push_left_s > 0.0)


## On every computer: only the host pushes, and the others see the wind of it.
func _on_ring_passed(_index: int, _body: Node3D) -> void:
	var way: Vector3 = _broom.linear_velocity
	way.y = 0.0
	way = way.normalized()
	if absf(way.dot(_route.global_basis.z)) < cos(deg_to_rad(_route.data.ring_align_deg)):
		return
	_push_from = _broom.global_position
	_push_way = way
	_push_left_s = _route.data.ring_push_s
	_audio.play_at(&"gust_blow", _broom.global_position, RING_LOUD, RING_PITCH)


## Once a night, after the Route has moved to another island.
func _lay() -> void:
	if _layout != null and _laid_seed == _route.island_builder.base_seed:
		return
	_laid_seed = _route.island_builder.base_seed
	_layout = CrossingLayout.new(_route.data, _laid_seed)
	_debris.lay(_layout.debris, _layout.sizes)
	for index: int in _gusts.size():
		_gusts[index].transform = _layout.gusts[index]


func _follow_route() -> void:
	for gust: Gust in _gusts:
		gust.strength = _routes.tonight.gust_strength_mult
	_edges.lay(_route.data, _routes.tonight, _route.island_builder.base_seed)


func _hang_chests() -> void:
	var spots: Array[Vector3] = []
	for spot: Vector3 in _layout.chests:
		spots.append(to_global(spot))
	_chests.hang(spots)

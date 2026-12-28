@abstract
class_name GustGamesCheck
extends LootGamesCheck
## Base of the checks with clouds that blow in several real games: each one draws breath where
## everybody sees and hears it, and only then moves anybody.

const WARNING: String = "Rajada chegando"
## The whole breath is 2 s: what is left of it for a guest that hears of it late.
const BREATH_TICKS: int = 90
const STILL_M: float = 0.3
const BLOWN_M: float = 2.0
const STEADY_RAD: float = 0.1
const NEAR_M: float = 4.0
## Three clouds by turns of 7.5 s, and some more.
const ROUND_SEC: float = 30.0

var _shown: CrossingProbe
var _route: Route


func _new_probe() -> WinchProbe:
	_shown = CrossingProbe.new()
	return _shown


func _enter_with(players: int) -> void:
	await super(players)
	_route = current_scene.get_node(^"Route") as Route


## Until then the guest still shows the broom where it was, and looks around from there.
func _see_the_broom_near(there: Vector3, within_m: float = NEAR_M) -> void:
	await _until(func() -> bool: return _broom_shown().all(
			func(at: Vector3) -> bool: return at.distance_to(there) < within_m))


func _broom_shown() -> Array:
	return _shown.all_show("broom_at")


## Hovers with the brake on in the middle of the wind of that cloud, for one whole turn of it:
## how far every game shows it taken along.
func _blown_aside(what: String, gust: Gust) -> float:
	var way: Vector3 = -gust.global_basis.z
	await _is_over(gust)
	var middle: Vector3 = gust.global_position + way * _route.data.gust_aside_m
	_probe.broom().break_anchor()  # it moors by itself wherever it came down meanwhile
	_arena.place(_probe.broom(), middle, BodySnapshot.Move.LAID_OUT)
	await _all_show("captions", _shown.shown_by(PILOT, "captions"), "both heard the same clouds until now")
	var heading: float = _probe.broom().global_rotation.y
	await _is_announced(what, gust, _broom_shown, middle)
	await _until(func() -> bool: return _do_all_show(gust, CrossingProbe.RESTS))
	_equal(absf(angle_difference(heading, _probe.broom().global_rotation.y)) < STEADY_RAD, true,
			"and it never turns the broom for them")
	await _see_the_broom_near(_probe.broom().global_position, STILL_M)
	return _least_along(_broom_shown(), middle, way)


## It has just blown, so that a whole rest and a whole breath are still to come.
func _is_over(gust: Gust) -> void:
	await _until(func() -> bool: return _do_all_show(gust, CrossingProbe.BLOWS), ROUND_SEC)
	await _until(func() -> bool: return _do_all_show(gust, CrossingProbe.RESTS))


## From the next breath of that cloud until it blows. The places are what each game shows of
## whoever stands there.
func _is_announced(what: String, gust: Gust, places: Callable, there: Vector3) -> void:
	var way: Vector3 = -gust.global_basis.z
	var heard: Array = _warnings()
	await _until(func() -> bool: return CrossingProbe.WARNS in _shown.each_shows_doing(gust), ROUND_SEC)
	var breath: int = 0
	var early_m: float = 0.0
	while not CrossingProbe.BLOWS in _shown.each_shows_doing(gust) and breath < 600:
		breath += 1
		early_m = maxf(early_m, places.call().map(func(at: Vector3) -> float:
			return absf((at - there).dot(way))).max())
		await physics_frame
	var now: Array = _warnings()
	var have_all_heard: bool = range(now.size()).all(func(viewer: int) -> bool: return now[viewer] > heard[viewer])
	_equal([breath > BREATH_TICKS, have_all_heard, early_m < STILL_M], [true, true, true],
			"%s: every game shows and hears the cloud draw breath before any force (%d ticks, %.2f m)"
			% [what, breath, early_m])


func _do_all_show(gust: Gust, doing: String) -> bool:
	return _shown.each_shows_doing(gust).all(func(shown: String) -> bool: return shown == doing)


## How many each game heard.
func _warnings() -> Array:
	return _shown.all_show("captions").map(func(captions: Array) -> int: return captions.count(WARNING))


static func _least_along(places: Array, from: Vector3, way: Vector3) -> float:
	return places.map(func(at: Vector3) -> float: return (at - from).dot(way)).min()

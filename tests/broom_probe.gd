class_name BroomProbe
extends SyncProbe
## SyncProbe for broom_sync_check: also tells what each game shows of the broom,
## its crew, the shield and the bait.

const DT: float = 1.0 / 60.0

var _squawks: int = 0
var _hits: Array[String] = []
var _bait: Bait = null
var _shown_broom: Broom = null
var _before: Vector3 = Vector3.INF
var _slid: bool = false
var _worst_off_seat_m: float = 0.0
var _worst_correction_m: float = 0.0


func broom() -> Broom:
	return get_tree().current_scene.get_node(^"Broom") as Broom


func sync() -> BroomSync:
	return get_tree().current_scene.get_node(^"BroomSync") as BroomSync


func _observe() -> Dictionary:
	var report: Dictionary = super()
	var shown_broom: Broom = broom()
	_measure(shown_broom)
	if _shown_broom == null:
		_shown_broom = shown_broom
		shown_broom.impact_wobble.connect(func(_speed: float) -> void: _hits.append("wobble"))
		shown_broom.hard_landing.connect(func(_speed: float) -> void: _hits.append("hard landing"))
		shown_broom.get_shield().blocked.connect(func(_speed: float) -> void: _hits.append("blocked"))
	_watch_bait()
	var is_sliding: bool = shown_broom.get_crew().occupants().any(func(occupant: Node) -> bool:
		return SeatController.of(occupant).is_sliding())
	_slid = _slid or is_sliding
	report.merge({
		"seats": range(shown_broom.get_seat_count()).map(func(seat: int) -> int:
			var occupant: Node = shown_broom.get_crew().occupant_of(seat)
			return _slot_shown(occupant) if occupant != null else -1),
		"asleep": shown_broom.get_crew().occupants().filter(_is_asleep).map(_slot_shown),
		"sliding": is_sliding,
		"name_heights": shown_broom.get_crew().occupants().map(_name_height),
		"over_saddle_m": shown_broom.get_crew().occupants().map(_hips_over_saddle),
		"slid": _slid,
		"height": shown_broom.global_position.y,
		"heading": shown_broom.global_rotation.y,
		"speed": shown_broom.linear_velocity.length(),
		"anchored": shown_broom.is_anchored(),
		"turbo": shown_broom.is_turbo_active(),
		"shield": shown_broom.get_shield().is_up(),
		"bait": _bait != null,
		"flight": (get_tree().current_scene.get_node(^"FlightSign/Board/TitleLabel") as Label3D).text,
		"pulled": _pulled_arrows(shown_broom.get_node(^"PullArrows") as PullArrows),
		"squawks": _squawks,
		"hits": _hits,
		"off_seat_m": _worst_off_seat_m,
		"correction_m": _worst_correction_m,
		"denied": (wizard().get_node(^"PlayerHud") as PlayerHud).get_denied_text(),
		"prompt": (wizard().get_node(^"PlayerHud") as PlayerHud).get_prompt_text(),
		"objective": (wizard().get_node(^"PlayerHud") as PlayerHud).get_objective_text(),
	})
	return report


## The engine applies the moves of a tick after it, so the drawn frame is what to
## measure: how far any wizard is from its seat.
func _process(_delta: float) -> void:
	if not is_instance_valid(_shown_broom) or not _shown_broom.is_inside_tree():
		return
	for occupant: Node in _shown_broom.get_crew().occupants():
		var seat: SeatController = SeatController.of(occupant)
		if not seat.is_sliding():
			_worst_off_seat_m = maxf(_worst_off_seat_m, (occupant as Node3D).global_position.distance_to(
					_shown_broom.get_seat_marker(seat.get_seat_index()).global_position))


## The arrows that this game shows bigger than at rest, none when it shows no arrows.
func _pulled_arrows(arrows: PullArrows) -> Array:
	return range(4).filter(func(index: int) -> bool:
		return arrows.visible and (arrows.get_child(index) as Node3D).scale.x > 1.0)


func _is_asleep(occupant: Node) -> bool:
	return "(ausente)" in (occupant.get_node(^"NameLabel") as Label3D).text


func _name_height(occupant: Node) -> float:
	return (occupant.get_node(^"NameLabel") as Label3D).global_position.y


func _hips_over_saddle(occupant: Node) -> float:
	var skeleton: Skeleton3D = (occupant.get_node(^"VisualRoot") as WizardVisual).get_skeleton()
	var hips: Transform3D = skeleton.get_bone_global_pose(skeleton.find_bone("hips"))
	var seat: Marker3D = _shown_broom.get_seat_marker(SeatController.of(occupant).get_seat_index())
	var saddle: MeshInstance3D = seat.get_node(^"Mesh") as MeshInstance3D
	return ((skeleton.global_transform * hips).origin.y
			- (saddle.global_transform * saddle.get_aabb()).end.y)


## How far the broom moved in one tick beyond what its own velocity explains.
func _measure(shown_broom: Broom) -> void:
	if _before != Vector3.INF and not shown_broom.is_anchored():
		_worst_correction_m = maxf(_worst_correction_m, (shown_broom.global_position - _before
				- shown_broom.linear_velocity * DT).length())
	_before = shown_broom.global_position


func _watch_bait() -> void:
	var found: Array[Node] = sync().find_children("*", "Bait", true, false)
	if found.is_empty():
		_bait = null
	elif _bait == null:
		_bait = found[0] as Bait
		_bait.squawked.connect(func() -> void: _squawks += 1)


@rpc("authority", "call_local", "reliable")
func forget_measures() -> void:
	_slid = false
	_worst_off_seat_m = 0.0
	_worst_correction_m = 0.0


## What every game of the room shows, one value per game.
func all_show(what: String) -> Array:
	return players().map(func(viewer: int) -> Variant: return _report(viewer).get(what))


func shown_by(viewer: int, what: String) -> Variant:
	return _report(viewer).get(what)


func each_shows(what: String, value: Variant) -> bool:
	return all_show(what).all(func(shown_value: Variant) -> bool: return shown_value == value)


func players() -> Array:
	return range(4).filter(func(slot: int) -> bool: return _net.peer_at(slot) != 0)


## Everything a changed game could send to fly a broom that is not its own.
@rpc("authority", "call_remote", "reliable")
func cheat_at_broom(victim: int) -> void:
	var host: int = NetworkManagerNode.HOST_ID
	sync().request_act.rpc_id(host, SeatController.Act.BOARD, Vector3.FORWARD)
	sync().request_act.rpc_id(host, SeatController.Act.SWAP, Vector3.FORWARD)
	sync().request_act.rpc_id(host, SeatController.Act.VERB, Vector3(NAN, 0.0, 0.0))
	sync().request_act.rpc_id(host, 99 as SeatController.Act, Vector3.FORWARD)
	sync().request_fly.rpc_id(host, 1 << 40, Vector2(9.0, 9.0), true, true)
	var elsewhere: PackedByteArray = _far_from_now().to_bytes()
	for target: int in [host, victim]:
		sync().share_crew.rpc_id(target, PackedInt32Array([_me(), _me()]), PackedInt32Array([-1, -1]),
				BroomData.Flight.SPLIT)
		sync().share_broom.rpc_id(target, elsewhere, PackedByteArray([0, 0, 9]), PackedByteArray(), elsewhere)
		sync().show_hit.rpc_id(target, 9.0, BroomSync.Hit.HARD_LANDING)


## A place that every true one would be too old to replace.
func _far_from_now() -> BodySnapshot:
	var there: BodySnapshot = BodySnapshot.new()
	there.time = 1e5
	there.position = Vector3(9.0, 40.0, 9.0)
	return there

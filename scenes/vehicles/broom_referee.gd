class_name BroomReferee
extends RefCounted
## The host's answer to what a player asks of the broom: it happens here, or the
## reason comes back.

## A guest's wizard is a moment ahead of what the host sees of it.
const BOARD_REACH_M: float = SeatController.BOARD_RANGE_M + 1.5

var _broom: Broom
var _swaps: SeatSwaps
var _launcher: BaitLauncher


func _init(broom: Broom, swaps: SeatSwaps, launcher: BaitLauncher) -> void:
	_broom = broom
	_swaps = swaps
	_launcher = launcher
	broom.impact_wobble.connect(_on_impact_wobble)


## aim is where the player's camera looks. &"" when there is nothing to explain.
func answer(wizard: CharacterBody3D, act: SeatController.Act, aim: Vector3) -> StringName:
	var seat: int = _broom.get_crew().seat_of(wizard)
	if act == SeatController.Act.BOARD:
		return _board(wizard) if seat < 0 else &""
	if seat < 0 or SeatController.of(wizard).is_sliding():
		return &""
	match act:
		SeatController.Act.LEAVE:
			if not _broom.is_anchored():
				return &"broom_not_anchored"
			_broom.release_seat(wizard)
		SeatController.Act.SWAP:
			_swaps.ask(seat)
		SeatController.Act.VERB when aim.is_finite():
			return _use_verb(wizard, aim.normalized())
		SeatController.Act.WINCH when aim.is_finite():
			return _use_winch(wizard, aim.normalized())
		SeatController.Act.CRANE:
			return _use_crane(seat)
		SeatController.Act.HORN:
			return _use_horn(wizard)
		SeatController.Act.FLIGHT:
			return _change_flight()
	return &""


## The seats follow the number of players whenever nobody is flying.
func fit_group(players: int) -> void:
	if _broom.group_size != players:
		_broom.set_group_size(players)


func _board(wizard: CharacterBody3D) -> StringName:
	if not _broom.is_anchored() or wizard.global_position.distance_to(
			_broom.global_position) > BOARD_REACH_M:
		return &"no_anchored_broom_in_range"
	if CarryHands.of(wizard).is_busy():
		return &"hands_full"
	return &"" if _broom.claim_seat(wizard) >= 0 else &"seat_occupied"


func _use_verb(wizard: CharacterBody3D, aim: Vector3) -> StringName:
	if _broom.get_crew().can_use(wizard, &"shield"):
		return &"" if _broom.get_shield().raise() else &"shield_charging"
	if _broom.get_crew().can_use(wizard, &"bait"):
		return &"" if _launcher.throw(wizard, aim, _broom) else &"bait_out"
	# The pair's second seat has the winch and nothing else on this key.
	if _broom.get_crew().can_use(wizard, &"winch"):
		return _use_winch(wizard, aim)
	return &"seat_without_verb"


func _use_winch(wizard: CharacterBody3D, aim: Vector3) -> StringName:
	if not _broom.get_crew().can_use(wizard, &"winch"):
		return &"seat_without_winch"
	_broom.get_winch().use(Winch.eye_of(wizard), aim)
	return &""


func _use_crane(seat: int) -> StringName:
	if _broom.flight != BroomData.Flight.CLASSIC:
		return &"flight_without_crane"
	if not _broom.get_seat_definition(seat).drives_axis(&"yaw"):
		return &"seat_without_crane"
	return &"" if _broom.get_crane().toggle() else &"crane_on_ground"


func _use_horn(wizard: CharacterBody3D) -> StringName:
	if not _broom.get_crew().can_use(wizard, &"horn"):
		return &"seat_without_horn" if _broom.flight == BroomData.Flight.CLASSIC else &"flight_horn_in_front"
	return &"" if _broom.get_horn().blow() else &"horn_out_of_breath"


## The next of the three flights, for everybody aboard.
func _change_flight() -> StringName:
	var can_switch: bool = _broom.group_size == 2 or (_broom.allow_solo_flights and _broom.group_size == 1)
	if not can_switch:
		return &"flight_for_pairs"
	var next: int = (_broom.flight + 1) % BroomData.Flight.size()
	if not _broom.is_anchored() or not _broom.set_group_size(_broom.group_size, next as BroomData.Flight):
		return &"flight_in_the_air"
	return &""


## Later, because a collision is reported while the physics is still busy with it.
func _on_impact_wobble(speed: float) -> void:
	_broom.get_cargo().slide.call_deferred(speed, _broom.linear_velocity * 0.4)

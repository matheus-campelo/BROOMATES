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
	return &""


## The seats follow the number of players whenever nobody is flying.
func fit_group(players: int) -> void:
	if _broom.group_size != clampi(players, 2, NetworkManagerNode.MAX_PLAYERS):
		_broom.set_group_size(players)


func _board(wizard: CharacterBody3D) -> StringName:
	if not _broom.is_anchored() or wizard.global_position.distance_to(
			_broom.global_position) > BOARD_REACH_M:
		return &"no_anchored_broom_in_range"
	return &"" if _broom.claim_seat(wizard) >= 0 else &"seat_occupied"


func _use_verb(wizard: CharacterBody3D, aim: Vector3) -> StringName:
	if _broom.get_crew().can_use(wizard, &"shield"):
		return &"" if _broom.get_shield().raise() else &"shield_charging"
	if _broom.get_crew().can_use(wizard, &"bait"):
		return &"" if _launcher.throw(wizard, aim, _broom) else &"bait_out"
	return &"seat_without_verb"

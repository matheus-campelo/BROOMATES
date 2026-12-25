class_name InputGate
extends RefCounted
## CONTRACTS 2.3: many keys do two jobs, so only the fields that the wizard's
## state uses get through. Looking around, pinging and talking always do.
##
## Whatever was held while the state changed stays silent until it is let go:
## holding "forward" onto the broom must not make it climb.

enum State { ON_FOOT, SEATED, TUMBLED, INSPECTING }

## Each field of InputSnapshot that belongs to a state, with its neutral value.
const FIELDS: Dictionary[State, Dictionary] = {
	State.ON_FOOT: {
		&"move_vector": Vector2.ZERO,
		&"sprint_held": false,
		&"crouch_held": false,
		&"jump_held": false,
		&"jump_just_pressed": false,
		&"interact_held": false,
		&"interact_just_pressed": false,
		&"grab_held": false,
		&"grab_just_pressed": false,
		&"throw_held": false,
		&"throw_just_pressed": false,
		&"cast_just_pressed": false,
		&"inspect_grimoire_held": false,
		&"inspect_contract_held": false,
		&"spell_next_just_pressed": false,
		&"spell_prev_just_pressed": false,
	},
	State.INSPECTING: {
		&"move_vector": Vector2.ZERO,
		&"crouch_held": false,
		&"inspect_grimoire_held": false,
		&"inspect_contract_held": false,
	},
	# E leaves an anchored broom, and the second local player grabs with the bell.
	State.SEATED: {
		&"interact_held": false,
		&"interact_just_pressed": false,
		&"grab_held": false,
		&"grab_just_pressed": false,
		&"bell_just_pressed": false,
		&"seat_yaw_axis": 0.0,
		&"seat_alt_axis": 0.0,
		&"seat_turbo_held": false,
		&"seat_brake_held": false,
		&"seat_verb_held": false,
		&"seat_verb_just_pressed": false,
		&"seat_swap_just_pressed": false,
		&"seat_winch_just_pressed": false,
		&"seat_crane_just_pressed": false,
		&"seat_flight_just_pressed": false,
	},
	State.TUMBLED: {},
}

var _state: State = State.ON_FOOT
## The last state that was not a tumble: falling over on the way does not make a
## wizard let go of "forward".
var _upright: State = State.ON_FOOT
var _held_over: Dictionary[StringName, bool] = {}


func enter(state: State) -> void:
	var was_inspect_swap: bool = (
		(_state == State.ON_FOOT and state == State.INSPECTING)
		or (_state == State.INSPECTING and state == State.ON_FOOT)
	)
	_state = state
	if state == State.TUMBLED or (state == State.ON_FOOT and _upright == state):
		return
	_upright = state
	if was_inspect_swap:
		return
	_held_over.clear()
	for field: StringName in FIELDS[state]:
		_held_over[field] = true


## The click that only brings the mouse back into the game: what starts with it waits to
## be let go too, and what was already held goes on.
func skip_click(input: InputSnapshot) -> void:
	for field: StringName in FIELDS[_state]:
		if not input.get(field):
			_held_over[field] = true


func apply(input: InputSnapshot) -> void:
	for field: StringName in _held_over.keys():
		if not input.get(field):
			_held_over.erase(field)
	for state: State in FIELDS:
		for field: StringName in FIELDS[state]:
			if _held_over.has(field) or not FIELDS[_state].has(field):
				input.set(field, FIELDS[state][field])

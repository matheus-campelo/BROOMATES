class_name InputSnapshot
extends Node
@export var analog_deadzone: float = 0.18
@export var analog_curve_exponent: float = 1.35

## Campos do snapshot completo de input (verbos + assento) e sua forma
## serializavel em Dictionary. Separado do PlayerInput pelo teto de
## linhas: aqui mora o DADO, la mora a
## amostragem do device local (perfil P1/P2) e a semantica de pulo.
## Quem consome le os campos publicos; quem produz (device ou
## teste) preenche via apply_snapshot_data()/inject_snapshot_data().

## Snapshot do tick atual (convencao Input.get_vector: y+ = para tras).
var move_vector: Vector2 = Vector2.ZERO
var look_vector: Vector2 = Vector2.ZERO
var sprint_held: bool = false
var crouch_held: bool = false
var jump_held: bool = false
var jump_just_pressed: bool = false
var interact_held: bool = false
var interact_just_pressed: bool = false
var grab_held: bool = false
var grab_just_pressed: bool = false
var throw_held: bool = false
var throw_just_pressed: bool = false
var bell_just_pressed: bool = false
var seat_yaw_axis: float = 0.0
var seat_alt_axis: float = 0.0
var seat_turbo_held: bool = false
var seat_brake_held: bool = false
var seat_verb_held: bool = false
var seat_verb_just_pressed: bool = false
var seat_swap_just_pressed: bool = false
var seat_winch_just_pressed: bool = false
var seat_crane_just_pressed: bool = false
var seat_flight_just_pressed: bool = false
var cast_just_pressed: bool = false
var inspect_grimoire_held: bool = false
var inspect_contract_held: bool = false
var spell_next_just_pressed: bool = false
var spell_prev_just_pressed: bool = false
var ping_held: bool = false
var ping_just_pressed: bool = false
var voice_ptt_held: bool = false

var _injected: Dictionary = {}


## Snapshot serializavel completo (rede/teste/replay).
func make_snapshot() -> Dictionary:
	return {
		&"move": move_vector, &"look": look_vector,
		&"sprint": sprint_held, &"crouch": crouch_held,
		&"jump_held": jump_held, &"jump_edge": jump_just_pressed,
		&"interact_held": interact_held, &"interact_edge": interact_just_pressed,
		&"grab_held": grab_held, &"grab_edge": grab_just_pressed,
		&"throw_held": throw_held, &"throw_edge": throw_just_pressed,
		&"bell_edge": bell_just_pressed,
		&"seat_yaw": seat_yaw_axis, &"seat_alt": seat_alt_axis,
		&"seat_turbo": seat_turbo_held, &"seat_brake": seat_brake_held,
		&"seat_verb_held": seat_verb_held, &"seat_verb_edge": seat_verb_just_pressed,
		&"seat_swap_edge": seat_swap_just_pressed,
		&"seat_winch_edge": seat_winch_just_pressed,
		&"seat_crane_edge": seat_crane_just_pressed,
		&"seat_flight_edge": seat_flight_just_pressed,
		&"cast_edge": cast_just_pressed,
		&"inspect_grimoire": inspect_grimoire_held,
		&"inspect_contract": inspect_contract_held,
		&"spell_next_edge": spell_next_just_pressed,
		&"spell_prev_edge": spell_prev_just_pressed,
		&"ping_held": ping_held, &"ping_edge": ping_just_pressed,
		&"voice_ptt": voice_ptt_held,
	}


## Injeta snapshot completo p/ o proximo poll() (teste).
func inject_snapshot_data(data: Dictionary) -> void:
	_injected = data.duplicate()


## Compat: injecao parcial antiga (locomocao) vira snapshot completo.
func inject_snapshot(move: Vector2, look: Vector2, sprint: bool,
		crouch: bool, jump_is_held: bool, jump_edge: bool) -> void:
	inject_snapshot_data({
		&"move": move, &"look": look, &"sprint": sprint,
		&"crouch": crouch, &"jump_held": jump_is_held,
		&"jump_edge": jump_edge,
	})


func _apply_snapshot_data(data: Dictionary) -> void:
	var raw_move: Vector2 = data.get(&"move", Vector2.ZERO) as Vector2
	var raw_look: Vector2 = data.get(&"look", Vector2.ZERO) as Vector2
	move_vector = shape_analog(raw_move, analog_deadzone, analog_curve_exponent)
	look_vector = shape_analog(raw_look, analog_deadzone, analog_curve_exponent)
	sprint_held = bool(data.get(&"sprint", false))
	crouch_held = bool(data.get(&"crouch", false))
	jump_held = bool(data.get(&"jump_held", false))
	jump_just_pressed = bool(data.get(&"jump_edge", false))
	interact_held = bool(data.get(&"interact_held", false))
	interact_just_pressed = bool(data.get(&"interact_edge", false))
	grab_held = bool(data.get(&"grab_held", false))
	grab_just_pressed = bool(data.get(&"grab_edge", false))
	throw_held = bool(data.get(&"throw_held", false))
	throw_just_pressed = bool(data.get(&"throw_edge", false))
	bell_just_pressed = bool(data.get(&"bell_edge", false))
	seat_yaw_axis = clampf(float(data.get(&"seat_yaw", 0.0)), -1.0, 1.0)
	seat_alt_axis = clampf(float(data.get(&"seat_alt", 0.0)), -1.0, 1.0)
	seat_turbo_held = bool(data.get(&"seat_turbo", false))
	seat_brake_held = bool(data.get(&"seat_brake", false))
	seat_verb_held = bool(data.get(&"seat_verb_held", false))
	seat_verb_just_pressed = bool(data.get(&"seat_verb_edge", false))
	seat_swap_just_pressed = bool(data.get(&"seat_swap_edge", false))
	seat_winch_just_pressed = bool(data.get(&"seat_winch_edge", false))
	seat_crane_just_pressed = bool(data.get(&"seat_crane_edge", false))
	seat_flight_just_pressed = bool(data.get(&"seat_flight_edge", false))
	cast_just_pressed = bool(data.get(&"cast_edge", false))
	inspect_grimoire_held = bool(data.get(&"inspect_grimoire", false))
	inspect_contract_held = bool(data.get(&"inspect_contract", false))
	spell_next_just_pressed = bool(data.get(&"spell_next_edge", false))
	spell_prev_just_pressed = bool(data.get(&"spell_prev_edge", false))
	ping_held = bool(data.get(&"ping_held", false))
	ping_just_pressed = bool(data.get(&"ping_edge", false))
	voice_ptt_held = bool(data.get(&"voice_ptt", false))


## Deadzone radial com reescala + curva, magnitude preservada em [0,1].
static func shape_analog(raw: Vector2, deadzone: float, exponent: float) -> Vector2:
	var magnitude: float = raw.length()
	if magnitude <= deadzone or magnitude <= 0.0001:
		return Vector2.ZERO
	var rescaled: float = clampf((magnitude - deadzone) / (1.0 - deadzone), 0.0, 1.0)
	var curved: float = pow(rescaled, maxf(exponent, 0.01))
	return raw / magnitude * curved

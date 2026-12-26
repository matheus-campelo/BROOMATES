class_name BroomFlight
extends RefCounted
## Fisica de voo da vassoura (extraido de broom.gd pelo teto de
## linhas): velocidade alvo (deriva/acelerador/turbo/freio), subida por altitude
## com efeito de peso, guinada com bank e auto-estabilizacao assistida
## (converge sem espiral, balanca no modelo aprendiz). Input vem do
## BroomCrew (snapshot do ocupante); tuning vem do BroomData.

const CRANE_YAW_FACTOR: float = 0.4
const EMPTY_SINK_SPEED: float = 0.8
const MAX_BANK_RAD: float = 0.38
const MAX_CARGO_TILT_RAD: float = 0.32

var _broom: Broom = null
var _crew: BroomCrew = null
var _feel: BroomFeel = null


func setup(broom: Broom, crew: BroomCrew, feel: BroomFeel) -> void:
	_broom = broom
	_crew = crew
	_feel = feel


func apply_linear(state: PhysicsDirectBodyState3D, basis_now: Basis,
		alt_axis: float, load_factor: float) -> void:
	var forward_flat: Vector3 = -basis_now.z
	forward_flat.y = 0.0
	forward_flat = forward_flat.normalized()
	var held_up: Vector3 = Vector3.UP * Broom.GRAVITY * (_broom.mass
			+ _broom.get_winch().get_hanging_mass())
	if _broom.get_crane().is_on():
		state.apply_central_force(
				_broom.mass * _broom.get_crane().accel(state, alt_axis) + held_up)
		return
	var empty: bool = _broom.get_crew_count() == 0
	var target_speed: float = _broom.data.max_speed if _feel.turbo_active else lerpf(
			_broom.data.drift_speed, _broom.data.cruise_speed, _broom.get_throttle())
	if _crew.read_brake() or empty: target_speed = 0.0
	var desired: Vector3 = forward_flat * target_speed
	# Peso reduz a subida alcancavel (GDD 3.2); vazia desce e ancora sozinha.
	desired.y = -EMPTY_SINK_SPEED if empty \
			else alt_axis * _broom.data.vertical_speed * clampf(load_factor, 0.3, 1.0)
	var accel: Vector3 = (desired - state.linear_velocity) * 1.6
	var max_h: float = _broom.data.forward_accel * load_factor
	var horiz: Vector3 = Vector3(accel.x, 0.0, accel.z)
	if horiz.length() > max_h: horiz = horiz.normalized() * max_h
	accel.x = horiz.x
	accel.z = horiz.z
	accel.y = clampf(accel.y, -_broom.data.lift_accel, _broom.data.lift_accel * load_factor)
	state.apply_central_force(_broom.mass * accel + held_up)


func cargo_tilt_rad() -> float:
	return clampf(-_broom.get_cargo_kg() * _broom.get_cargo_lateral_m() / 240.0,
			-MAX_CARGO_TILT_RAD, MAX_CARGO_TILT_RAD)


func apply_angular(state: PhysicsDirectBodyState3D, basis_now: Basis,
		yaw_axis: float, load_factor: float) -> void:
	var roll: float = atan2(basis_now.x.y, basis_now.y.y)
	var pitch: float = asin(clampf(-basis_now.z.y, -1.0, 1.0))
	var target_roll: float = (-yaw_axis * MAX_BANK_RAD + cargo_tilt_rad() + _feel.wobble_roll()
			+ _crew.get_pulls().sway())
	var target_pitch: float = (-0.10 if _feel.turbo_active else -0.04) + _feel.wobble_pitch()
	var gain: float = lerpf(1.6, 4.2, clampf(_broom.data.stability, 0.0, 1.0))
	if _feel.turbo_active: gain *= 0.8
	var yaw_rate: float = deg_to_rad(_broom.data.yaw_rate_deg) * sqrt(load_factor)
	if _feel.turbo_active: yaw_rate *= _broom.data.turbo_yaw_factor
	if _broom.get_crane().is_on():
		target_roll = cargo_tilt_rad()
		yaw_rate *= CRANE_YAW_FACTOR
	var local_w: Vector3 = Vector3((target_pitch - pitch) * gain,
			-yaw_axis * yaw_rate, (target_roll - roll) * gain)
	# Auto-estabilizacao assistida: converge sem espiral, mas balanca (aprendiz).
	state.angular_velocity = state.angular_velocity.lerp(basis_now * local_w, 0.35)


## Only cargo weighs the broom down, in the basket or on the hook: a full crew flies
## like a pair (GDD 3.2, the seats grow with the group and never decide who can play).
func load_factor() -> float:
	var hanging_kg: float = _broom.get_winch().get_hanging_mass() * BroomCargo.CARGO_KG_PER_MASS
	return 1.0 - (_broom.get_cargo_kg() + hanging_kg) / (_broom.get_total_mass_kg() + hanging_kg)

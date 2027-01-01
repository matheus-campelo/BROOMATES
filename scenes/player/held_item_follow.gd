class_name HeldItemFollow
extends RefCounted
## Follow fisico do item nas maos (extraido de player_hands.gd pelo
## teto de linhas): alvo no HoldPoint clampado contra parede
## (CarryCollision), feed-forward do delta rigido do hold frame e
## amortecimento exponencial — assentado a <=0,15 m do alvo mesmo
## andando/girando; pesado amortece mais devagar. As maos donas do
## estado (quem segura o que) chamam update() a cada tick.

## In one tick, no wizard goes this far on its own: somebody put it there.
const PUT_ELSEWHERE_M: float = 3.0
## Gradual, or the item would jump to the top of a counter in one tick.
const LIFT_MPS: float = 8.0

var _collision: CarryCollision = null
var _prev_target: Vector3 = Vector3.ZERO
var _prev_hold_basis: Basis = Basis.IDENTITY
var _has_prev: bool = false
var _lift_m: float = 0.0
## Alvo apos clamp de parede (criterio mensuravel de "item nas maos").
var hold_target: Vector3 = Vector3.ZERO


func setup(collision: CarryCollision) -> void:
	_collision = collision


func reset() -> void:
	_has_prev = false


func update(delta: float, body: RigidBody3D, hold_point: Marker3D,
		chest_position: Vector3, distance: float, pitch_offset: float,
		chest_height: float, follow_rate: float) -> void:
	hold_point.position = Vector3(hold_point.position.x, chest_height + pitch_offset, -distance)
	hold_target = _collision.clamp_target(chest_position, hold_point.global_position)
	var lift: float = _collision.lift_over(chest_position, hold_target)
	_lift_m = move_toward(_lift_m, lift, LIFT_MPS * delta) if _has_prev else lift
	hold_target.y += _lift_m
	if _has_prev and hold_target.distance_to(_prev_target) > PUT_ELSEWHERE_M:
		# Swept there, it would stop at the first wall on the way.
		body.global_position = hold_target
		body.reset_physics_interpolation()
		_prev_target = hold_target
	# Feed-forward: item acompanha o delta do alvo (clampado) preservando
	# o offset; amortecimento so fecha o offset inicial do grab.
	var carried_pos: Vector3 = body.global_position
	var carried_basis: Basis = body.global_basis
	if _has_prev:
		var delta_basis: Basis = (hold_point.global_basis.orthonormalized()
			* _prev_hold_basis.inverse()).orthonormalized()
		carried_pos += hold_target - _prev_target
		carried_basis = (delta_basis * carried_basis).orthonormalized()
	_prev_target = hold_target
	_prev_hold_basis = hold_point.global_basis.orthonormalized()
	_has_prev = true
	var weight: float = 1.0 - exp(-follow_rate * delta)
	var next_pos: Vector3 = carried_pos.lerp(hold_target, weight)
	if next_pos.distance_to(hold_target) < 0.002:
		next_pos = hold_target
	body.global_basis = carried_basis.slerp(
		hold_point.global_basis.orthonormalized(), weight).orthonormalized()
	var from_pos: Vector3 = body.global_position
	if _lift_m > 0.0:
		# Up before across, or the front of the counter stops it on the way.
		from_pos = _collision.sweep(from_pos,
			Vector3(from_pos.x, maxf(from_pos.y, next_pos.y), from_pos.z))
	body.global_position = _collision.sweep(from_pos, next_pos)

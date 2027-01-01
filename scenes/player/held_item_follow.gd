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
## This far over its target, the item is still on its way down from something.
const LIFTED_M: float = 0.1
## A sign is far higher than a counter: the hands move for one this long before they reach it.
const SIGN_AHEAD_S: float = 0.25

var _collision: CarryCollision = null
var _prev_target: Vector3 = Vector3.ZERO
var _prev_at_hand: Vector3 = Vector3.ZERO  # the target before the lift
var _prev_hold_basis: Basis = Basis.IDENTITY
var _has_prev: bool = false
var _shift_m: float = 0.0  # up over something, or down under a board
## Alvo apos clamp de parede (criterio mensuravel de "item nas maos").
var hold_target: Vector3 = Vector3.ZERO


func setup(collision: CarryCollision) -> void:
	_collision = collision


func reset() -> void:
	_has_prev = false
	_shift_m = 0.0


## How far over its usual height the item is, under it below 0.
func get_shift_m() -> float:
	return _shift_m


func update(delta: float, body: RigidBody3D, hold_point: Marker3D,
		chest_position: Vector3, distance: float, pitch_offset: float,
		chest_height: float, follow_rate: float) -> void:
	hold_point.position = Vector3(hold_point.position.x, chest_height + pitch_offset, -distance)
	hold_target = _collision.clamp_target(chest_position, hold_point.global_position)
	var lift: float = _collision.lift_over(chest_position, hold_target)
	var step: Vector3 = (hold_target - _prev_at_hand) * Vector3(1.0, 0.0, 1.0)
	_prev_at_hand = hold_target
	var duck: float = _collision.duck_under(chest_position, hold_target)
	if _has_prev and step.length() < PUT_ELSEWHERE_M:
		var ahead: Vector3 = hold_target + step * (SIGN_AHEAD_S / delta)
		lift = maxf(lift, _collision.lift_over_blocks(chest_position, ahead))
		duck = maxf(duck, _collision.duck_under(chest_position, ahead))
	var shift: float = lift if lift > 0.0 else -duck
	_shift_m = move_toward(_shift_m, shift, LIFT_MPS * delta) if _has_prev else shift
	hold_target.y += _shift_m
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
	# No sweep covers a turn: a corner that swung into something low is over it at once.
	var swung_in: float = _collision.lift_over(chest_position, body.global_position)
	if swung_in > 0.0:
		body.global_position.y += swung_in
		next_pos.y = maxf(next_pos.y, body.global_position.y)
		_shift_m = maxf(_shift_m, lift)
	var swung_under: float = _collision.duck_under(chest_position, body.global_position)
	if swung_under > 0.0:
		body.global_position.y -= swung_under
		next_pos.y = minf(next_pos.y, body.global_position.y)
		_shift_m = minf(_shift_m, -duck)
	var from_pos: Vector3 = body.global_position
	if _shift_m != 0.0 or from_pos.y - hold_target.y > LIFTED_M:
		# Up before across, and across before down: a straight way meets the front of the
		# counter going up, and the back of a sign coming down. Under a board it is mirrored.
		var level: float = minf(from_pos.y, next_pos.y) if _shift_m < 0.0 \
				else maxf(from_pos.y, next_pos.y)
		from_pos = _collision.sweep(from_pos, Vector3(from_pos.x, level, from_pos.z))
		from_pos = _collision.sweep(from_pos, Vector3(next_pos.x, level, next_pos.z))
	body.global_position = _collision.sweep(from_pos, next_pos)
	# Touching what it is still passing, the slide can let an edge in for a tick.
	body.global_position.y += _collision.lift_over(chest_position, body.global_position)
	body.global_position.y -= _collision.duck_under(chest_position, body.global_position)

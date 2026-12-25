class_name JuiceBodyPhase
extends RefCounted
## The part of juice_integration_check about a jump and a fall, in the real arena.
## Intent: docs/PROGRESS.md M2.7d "squash sutil sem quebrar colisão, trauma proporcional
## ao impacto" and docs/ART_DIRECTION.md 4 "Squash & stretch: sutil no salto/pouso" and
## "camera shake/trauma proporcional a impactos": a loose thing coming back is no impact.

signal asserted(condition: bool, label: String)

const CLEAR_FLOOR: Vector3 = Vector3(12.0, 0.05, -14.0)
## What the wizard falls with (WizardPlayer.gravity), and the part of it that legs take.
const GRAVITY: float = 18.0
const LEGS_TAKE_MPS: float = 6.0

var _flight: JuiceFlightPhase
var _wizard: WizardPlayer
var _model: Node3D
var _solid: CollisionShape3D
var _tallest: float
var _shortest: float
var _trauma: float
var _feet_moved: float
var _body_changed: bool


func play(wizard: WizardPlayer, flight: JuiceFlightPhase) -> void:
	_flight = flight
	_wizard = wizard
	_model = wizard.get_node(^"VisualRoot/WizardModel") as Node3D
	_solid = wizard.get_node(^"CollisionShape3D") as CollisionShape3D
	await _a_jump_stretches_and_its_landing_squashes()
	await _a_longer_fall_squashes_and_shakes_more()


func _a_jump_stretches_and_its_landing_squashes() -> void:
	_flight.teleport(_wizard, CLEAR_FLOOR)
	await _flight.frames(60)
	await _watch(func() -> void: _flight.tap(&"jump"))
	_assert(_tallest > 1.04 and _tallest < 1.15 and _shortest < 0.96 and _shortest > 0.85,
			"a jump stretches the model and its landing squashes it, both by a little (%.2f to %.2f)"
			% [_shortest, _tallest])
	_assert(absf(_model.scale.y - 1.0) < 0.005, "and it is itself again after")
	_assert(not _body_changed and _feet_moved == 0.0,
			"the capsule and the rays of the climb stay as they were, and the feet on their place")


func _a_longer_fall_squashes_and_shakes_more() -> void:
	var heights: Array[float] = []
	for metres: float in [1.5, 2.5]:
		await _watch(_fall_as_loose_things_come_back.bind(metres))
		heights.append(_shortest)
		var expected: float = (sqrt(2.0 * GRAVITY * metres) - LEGS_TAKE_MPS) / 10.0
		_assert(absf(_trauma - expected) < 0.04,
				"a fall of %.1f m shakes the camera by %.2f (%.2f)" % [metres, expected, _trauma])
	_assert(heights[1] < heights[0] - 0.02 and heights[1] > 0.8,
			"the longer one squashes the model more, and still not much (%s)" % [heights])


## Bug: a beard back from the abyss 62 ms after the landing shook the camera by 0.52, not 0.35.
func _fall_as_loose_things_come_back(metres: float) -> void:
	var loose: Array[Node] = _wizard.get_tree().get_nodes_in_group(&"detached_cosmetic")
	_assert(loose.size() == 2, "the hat and the beard of the tumble still lie around")
	loose.append(_wizard.get_node(^"../TestLightBox"))
	_flight.teleport(_wizard, CLEAR_FLOOR + Vector3.UP * metres)
	await _flight.frames(2)
	while not _wizard.is_on_floor():
		await _flight.frames(1)
	for thing: Node3D in loose:
		(_wizard.get_node(^"../GreyboxArena") as GreyboxArena).queue_return(thing)


func _watch(act: Callable) -> void:
	var rays: Node3D = _wizard.get_node(^"VisualRoot") as Node3D
	var height: float = (_solid.shape as CapsuleShape3D).height
	var place: Transform3D = _solid.transform
	_tallest = 1.0
	_shortest = 1.0
	_trauma = 0.0
	_feet_moved = 0.0
	_body_changed = false
	act.call()
	for tick: int in 100:
		await _flight.frames(1)
		_tallest = maxf(_tallest, _model.scale.y)
		_shortest = minf(_shortest, _model.scale.y)
		_trauma = maxf(_trauma, _flight.juice.get_trauma())
		_feet_moved = maxf(_feet_moved, _model.position.length())
		_body_changed = _body_changed or (_solid.shape as CapsuleShape3D).height != height \
				or _solid.transform != place or not rays.scale.is_equal_approx(Vector3.ONE)


func _assert(condition: bool, label: String) -> void:
	asserted.emit(condition, label)

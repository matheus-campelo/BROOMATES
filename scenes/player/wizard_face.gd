class_name WizardFace
extends RefCounted
## The face of one wizard (docs/progress/m4.md, M4.1c): it blinks now and then, makes an
## O with its mouth in a tumble or a fall, and grimaces under a heavy item. It moves the
## shape keys of char_wizard.glb, so every computer sees the face of every wizard.

const BLINK: StringName = &"blink"
const MOUTH_O: StringName = &"mouth_o"
const GRIMACE: StringName = &"effort_grimace"

var _data: WizardLifeData = load(WizardLifeRig.LIFE_DATA_PATH) as WizardLifeData
var _skeleton: Skeleton3D = null
var _shown: Dictionary[StringName, float] = {BLINK: 0.0, MOUTH_O: 0.0, GRIMACE: 0.0}
## Counts down to the next blink, and below zero through it.
var _blink_in: float = 0.0


func _init(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton
	if _parts_with(BLINK).is_empty():
		push_error("The wizard's model has no face to move (shape key '%s')" % BLINK)
	_plan_blink()


func feed(delta: float, grounded: bool, vertical_velocity: float, heavy: bool, tumbled: bool,
		seated: bool) -> void:
	var falling: bool = not grounded and not seated and vertical_velocity < -_data.face_fall_mps
	var astonished: bool = tumbled or falling
	var strained: bool = heavy and not astonished
	var step: float = delta / _data.face_ease_sec
	_show(MOUTH_O, move_toward(_shown[MOUTH_O], float(astonished), step))
	_show(GRIMACE, move_toward(_shown[GRIMACE], float(strained), step))
	# Both move the eyelids too: a blink on top would push them through the eyes.
	if astonished or strained:
		_show(BLINK, move_toward(_shown[BLINK], 0.0, step))
		_plan_blink()
		return
	_blink_in -= delta
	if _blink_in <= -_data.blink_sec:
		_plan_blink()
	# Above one for the middle third, which keeps the eyes shut for a moment.
	_show(BLINK, clampf(1.15 * sin(PI * -_blink_in / _data.blink_sec), 0.0, 1.0) if _blink_in < 0.0 else 0.0)


func _plan_blink() -> void:
	_blink_in = randf_range(_data.blink_every_min_sec, _data.blink_every_max_sec)


func _show(shape: StringName, weight: float) -> void:
	if weight == _shown[shape]:
		return
	_shown[shape] = weight
	for part: MeshInstance3D in _parts_with(shape):
		part.set_blend_shape_value(part.find_blend_shape_by_name(shape), weight)


## Looked up each time, for the beard, which makes way for the O, can be changed for another.
func _parts_with(shape: StringName) -> Array[Node]:
	return _skeleton.find_children("*", "MeshInstance3D", true, false).filter(
			func(part: MeshInstance3D) -> bool: return part.find_blend_shape_by_name(shape) >= 0)

class_name BroomCrane
extends Node3D
## Crane mode (GDD 3.2): the pilot locks the broom over a hole in a roof and it stays
## there, level, against gusts and loads, while the operator lifts things out. The
## seats go on nudging it: altitude moves the point it holds, direction turns it.
##
## Tree: Broom > BroomCrane (Node3D) > Halo (Node3D) > meshes

signal locked
signal freed

## How fast it goes back to its point (rad/s); critically damped, so it never swings.
const STIFFNESS: float = 2.6
const HOLD_ACCEL: float = 9.0
const NUDGE_SPEED: float = 1.1
## How far ahead of the broom a seat may move the point: a little more than the broom
## trails by in the open, so that a floor or a roof in the way stores nothing to undo.
const LEAD_M: float = 2.1 * NUDGE_SPEED / STIFFNESS
## Pilots stop the broom over the hole, not its nose, which is 2.3 m ahead: anything to
## lift this near the nose is what they came for.
const GRASP_M: float = 3.5
## The point follows a broom that something carried further away than this.
const LEASH_M: float = 4.0
const HALO_TURNS_PER_S: float = 0.18
const POP_S: float = 0.3

var _on: bool = false
var _point: Vector3 = Vector3.ZERO
var _tween: Tween = null

@onready var _broom: Broom = get_parent() as Broom
@onready var _halo: Node3D = $Halo


func _ready() -> void:
	MeshMerge.merge(_halo)
	_broom.impact_wobble.connect(_on_impact_wobble)


func is_on() -> bool: return _on


## False on the ground, where there is nothing to hover over.
func toggle() -> bool:
	if not _on and _broom.is_anchored():
		return false
	# Where it would stop anyway, so that locking it in flight does not yank it back,
	# with the hook right over whatever is there to lift.
	_point = _broom.global_position + _broom.linear_velocity / STIFFNESS
	var below: PhysicsBody3D = _broom.get_winch().find_below(GRASP_M)
	if below != null:
		var off: Vector3 = (below.global_position - _broom.get_winch().get_muzzle_position()
				+ _broom.global_position - _point)
		_point += Vector3(off.x, 0.0, off.z)
	_set_on(not _on)
	return true


## On a guest's computer the host says whether it holds.
func show_state(on: bool) -> void:
	_set_on(on)


## What keeps the broom on its point, on top of holding its weight.
func accel(state: PhysicsDirectBodyState3D, alt_axis: float) -> Vector3:
	var height: float = state.transform.origin.y
	var lead: float = maxf((_point.y - height) * signf(alt_axis), 0.0)
	if alt_axis != 0.0 and lead < LEAD_M:
		_point.y = height + signf(alt_axis) * lead + alt_axis * NUDGE_SPEED * state.step
	var off: Vector3 = _point - state.transform.origin
	if off.length() > LEASH_M:
		off = off.limit_length(LEASH_M)
		_point = state.transform.origin + off
	return (off * STIFFNESS * STIFFNESS
			- state.linear_velocity * 2.0 * STIFFNESS).limit_length(HOLD_ACCEL)


func _physics_process(_delta: float) -> void:
	if _broom.is_anchored() or not _broom.get_crew().is_driven(&"yaw"):
		_set_on(false)


func _on_impact_wobble(_speed: float) -> void:
	# A guest hears of the knock before its delayed picture of the broom gets there.
	if is_physics_processing():
		_set_on(false)


func _process(delta: float) -> void:
	_halo.rotation.y += TAU * HALO_TURNS_PER_S * delta


func _set_on(on: bool) -> void:
	if on == _on:
		return
	_on = on
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_BACK)
	if on:
		_halo.visible = true
		_halo.scale = Vector3.ONE * 0.1
		_tween.tween_property(_halo, ^"scale", Vector3.ONE, POP_S)
		locked.emit()
	else:
		_tween.tween_property(_halo, ^"scale", Vector3.ONE * 0.1, POP_S)
		_tween.tween_callback(_halo.hide)
		freed.emit()

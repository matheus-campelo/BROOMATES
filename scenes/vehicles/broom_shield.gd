class_name BroomShield
extends Node3D
## The front shield (GDD 3.2): a glass pot lid that pops out before the nose and
## takes one crash there, so nobody wobbles and no hat flies.
##
## Tree: Broom > BroomShield (Node3D, at the nose) > Lid (Node3D) > meshes

signal raised
signal blocked(speed: float)

## Cosine of the widest angle between the nose and a crash it can take.
const FRONT_COS: float = 0.6
const POP_S: float = 0.28

var _up_s: float = 0.0
var _cooldown_s: float = 0.0
var _tween: Tween = null

@onready var _broom: Broom = get_parent() as Broom
@onready var _lid: Node3D = $Lid
## What a carried item sees of the raised lid.
@onready var _carry_block: CollisionShape3D = $"../NoseCarryBlock/Shield"


func _ready() -> void:
	MeshMerge.merge(_lid)


func is_up() -> bool:
	return _up_s > 0.0


## 1 is ready to raise.
func get_charge() -> float:
	return 0.0 if is_up() else 1.0 - _cooldown_s / _broom.data.shield_cooldown_s


func raise() -> bool:
	if get_charge() < 1.0:
		return false
	_put_up()
	return true


## True when the shield takes this crash, which is all it does before going away.
func absorb(velocity: Vector3) -> bool:
	if not is_up() or velocity.length() < _broom.data.impact_wobble_speed \
			or velocity.normalized().dot(-global_basis.z) < FRONT_COS:
		return false
	_put_away()
	blocked.emit(velocity.length())
	return true


## On a guest's computer the host says how the shield is.
func show_state(up: bool, charge: float) -> void:
	if up and not is_up():
		_put_up()
	elif is_up() and not up:
		_put_away()
	if not up:
		_cooldown_s = (1.0 - charge) * _broom.data.shield_cooldown_s


func _physics_process(delta: float) -> void:
	_cooldown_s = maxf(_cooldown_s - delta, 0.0)
	if is_up():
		_up_s -= delta
		if not is_up():
			_put_away()


func _put_up() -> void:
	_up_s = _broom.data.shield_time_s
	_lid.visible = true
	_carry_block.disabled = false
	_lid.scale = Vector3.ONE * 0.1
	_restart_tween().tween_property(_lid, ^"scale", Vector3.ONE, POP_S)
	raised.emit()


func _put_away() -> void:
	_up_s = 0.0
	_carry_block.disabled = true
	_cooldown_s = _broom.data.shield_cooldown_s
	_restart_tween().tween_property(_lid, ^"scale", Vector3.ONE * 0.1, POP_S)
	_tween.tween_callback(_lid.hide)


func _restart_tween() -> Tween:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_BACK)
	return _tween

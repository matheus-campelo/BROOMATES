class_name BaitLauncher
extends Node
## Whoever has the bait throws it from here, one at a time, on the host. A guest
## shows the host's bait from the bytes that BroomSync brings.
##
## Tree: BroomSync > BaitLauncher (Node) > Bait, while one is out

const BAIT_SCENE: PackedScene = preload("res://scenes/vehicles/bait.tscn")
const HAND_HEIGHT_M: float = 1.1
const HAND_REACH_M: float = 0.8
## Past the hats in front, or its own thrower would never see it fly.
const HAND_ASIDE_M: float = 0.7
const TOSS_UP: float = 4.0

var _audio: AudioManagerNode
var _vfx: VfxDirector
var _bait: Bait = null
var _mirror: BodyMirror = null

@onready var _noise: NoiseSystemNode = get_node(^"/root/NoiseSystem")


func _init(audio: AudioManagerNode, vfx: VfxDirector) -> void:
	_audio = audio
	_vfx = vfx


func is_out() -> bool:
	return is_instance_valid(_bait)


## False while the last one still hops about.
func throw(wizard: Node3D, aim: Vector3, broom: Broom) -> bool:
	if is_out():
		return false
	_add_bait()
	var hand: Vector3 = (Vector3.UP * HAND_HEIGHT_M + aim * HAND_REACH_M
			+ aim.cross(Vector3.UP).normalized() * HAND_ASIDE_M)
	_bait.throw(wizard.global_position + hand,
			broom.linear_velocity + aim * broom.data.bait_throw_speed + Vector3.UP * TOSS_UP,
			broom.data.bait_life_s)
	return true


## Empty while none is out.
func to_bytes(time: float) -> PackedByteArray:
	if not is_out():
		return []
	return BodyMirror.snapshot_of(_bait, time, _bait.get_hops()).to_bytes()


func receive(bytes: PackedByteArray, now: float) -> void:
	var place: BodySnapshot = BodySnapshot.from_bytes(bytes)
	if place == null:
		if _bait != null:
			_bait.ran_down.emit()
			_bait.queue_free()
			_bait = null
		return
	if _bait == null:
		_add_bait()
		_mirror = BodyMirror.new(_bait)
	_mirror.receive(place, now)


func advance(now: float, delta: float) -> void:
	if _bait != null:
		_bait.show_hops(_mirror.advance(now, delta).flags)


func _add_bait() -> void:
	var bait: Bait = BAIT_SCENE.instantiate() as Bait
	add_child(bait)
	bait.squawked.connect(func() -> void:
		_audio.play_at(&"squawk", bait.global_position, 1.0)
		_noise.emit_noise(bait.global_position, NoiseSystemNode.DATA.bait_m, &"bait"))
	bait.ran_down.connect(func() -> void: _vfx.play_dust_at(bait.global_position, 0.8))
	_bait = bait

class_name WizardCast
extends SkeletonModifier3D
## The Guild's four gestures, layered over locomotion after the host accepts a cast.
## Tree: WizardVisual > model > Skeleton3D > WizardCast

const RIGHT: Array[StringName] = [&"upper_arm_r", &"forearm_r"]
const LEFT: Array[StringName] = [&"upper_arm_l", &"forearm_l"]

var _spell: StringName
var _hands: CarryHands
var _seconds: float = 0.0
var _duration: float = 0.0


static func perform(caster: CharacterBody3D, spell: StringName, tuning: VfxTuningData) -> void:
	var skeleton: Skeleton3D = (caster.get_node(^"VisualRoot") as WizardVisual).get_skeleton()
	if skeleton == null:
		return
	var cast: WizardCast = skeleton.get_node_or_null(^"WizardCast") as WizardCast
	if cast == null:
		cast = WizardCast.new()
		cast.name = &"WizardCast"
		cast._hands = CarryHands.of(caster)
		skeleton.add_child(cast)
	cast._spell = spell
	cast._seconds = 0.0
	match spell:
		&"telekinetic_push": cast._duration = tuning.push_sec
		&"swap": cast._duration = tuning.swap_sec
		&"unstable_levitation": cast._duration = 0.9
		&"chaotic_magnet": cast._duration = tuning.magnet_sec


func _process(delta: float) -> void:
	_seconds += delta
	influence = smoothstep(0.0, 0.08, _seconds) * (1.0 - smoothstep(0.65, 1.0, _seconds / _duration))
	if _seconds >= _duration:
		queue_free()


func _process_modification() -> void:
	if _hands.is_busy() or _hands.raised.is_up() or bool(_hands.get_parent().call(&"is_tumbled")):
		return
	var part: float = _seconds / _duration
	match _spell:
		&"telekinetic_push":
			# Pump both elbows back, then slam both palms forward.
			var shove: float = smoothstep(0.12, 0.34, part)
			var elbow: Vector3 = Vector3(1, 0, 0.6).lerp(Vector3(0.2, 0.2, -1), shove)
			_pair(elbow, Vector3(-0.2, 0.15, -1))
		&"swap":
			# A switchman's semaphore reverses as the trails cross.
			var flip: float = 1.0 - 2.0 * smoothstep(0.22, 0.48, part)
			_arm(RIGHT, Vector3(1, flip, 0), Vector3(0.6, flip, -0.4))
			_arm(LEFT, Vector3(-1, -flip, 0), Vector3(-0.6, -flip, -0.4))
		&"unstable_levitation":
			# One hand hoists the load while the other balances it.
			var lift: float = smoothstep(0.0, 0.32, part)
			_arm(RIGHT, Vector3(0.55, lift, -0.4), Vector3(0, 1, -0.2))
			_arm(LEFT, Vector3(-1, -0.4, 0), Vector3(-1, 0.2 * sin(part * TAU), 0))
		&"chaotic_magnet":
			var wind: float = part * TAU * 2.0
			_pair(Vector3(1, -0.25, -0.35), Vector3(-0.8, sin(wind), -1.1 + cos(wind)))


func _pair(upper: Vector3, lower: Vector3) -> void:
	_arm(RIGHT, upper, lower)
	_arm(LEFT, upper.bounce(Vector3.RIGHT), lower.bounce(Vector3.RIGHT))


## Pose directions are relative to the upright model, not to the moving shoulder bones.
func _arm(bones: Array[StringName], upper: Vector3, lower: Vector3) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	for link: int in bones.size():
		var bone: int = skeleton.find_bone(bones[link])
		var pose: Transform3D = skeleton.get_bone_global_pose(bone)
		var toward: Vector3 = upper if link == 0 else lower
		pose.basis = Basis(Quaternion(pose.basis.y.normalized(), toward.normalized())) * pose.basis
		skeleton.set_bone_global_pose(bone, pose)

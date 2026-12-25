class_name WizardGreeting
extends SkeletonModifier3D
## The arcane greeting (GDD, ping_wheel): one hand lifts the hat, the other brings a pocket
## horn to the beard. It lies over whatever the wizard is doing and takes itself off at
## the end. Hands that carry or read are not free, and then only the hat hops.
##
## Tree: Skeleton3D > WizardGreeting, PocketHorn (BoneAttachment3D, pocket_horn.tscn)

const HORN_SCENE: PackedScene = preload("res://scenes/player/pocket_horn.tscn")
const LAST_SEC: float = 1.7
const RAISE_SEC: float = 0.22
## When the pocket_horn sound toots.
const TOOTS_SEC: Array[float] = [0.0, 0.3]
const TOOT_SEC: float = 0.24
## Drawn on the model at rest, right and left: where each elbow and each hand go.
const ELBOWS: Array[Vector3] = [Vector3(0.5, 1.02, -0.04), Vector3(-0.4, 0.84, -0.2)]
const HANDS: Array[Vector3] = [Vector3(0.49, 1.3, -0.04), Vector3(-0.12, 0.95, -0.42)]
const HAT_LIFT_M: float = 0.26
const HAT_HOP_M: float = 0.07
const HAT_TILT_RAD: float = 0.34

var _hands: CarryHands = null
var _horn: BoneAttachment3D = null
var _seconds: float = 0.0


## Nothing to show on the greybox of a wizard whose model is missing. Greeting again
## starts over.
static func perform(wizard: CharacterBody3D) -> void:
	var skeleton: Skeleton3D = (wizard.get_node(^"VisualRoot") as WizardVisual).get_skeleton()
	if skeleton == null:
		return
	var greeting: WizardGreeting = skeleton.get_node_or_null(^"WizardGreeting") as WizardGreeting
	if greeting != null:
		greeting._seconds = 0.0
		return
	greeting = WizardGreeting.new()
	greeting.name = &"WizardGreeting"
	greeting._hands = CarryHands.of(wizard)
	greeting._horn = HORN_SCENE.instantiate() as BoneAttachment3D
	skeleton.add_child(greeting._horn)
	skeleton.add_child(greeting)


func _process(delta: float) -> void:
	_seconds += delta
	if _seconds >= LAST_SEC:
		_horn.queue_free()
		queue_free()


func _process_modification() -> void:
	var weight: float = smoothstep(0.0, RAISE_SEC, _seconds) * (
			1.0 - smoothstep(LAST_SEC - RAISE_SEC, LAST_SEC, _seconds))
	var toot: float = 0.0
	for start: float in TOOTS_SEC:
		if _seconds >= start and _seconds < start + TOOT_SEC:
			toot = sin((_seconds - start) / TOOT_SEC * PI)
	var has_free_hands: bool = not _hands.is_busy() and not _hands.raised.is_up()
	_horn.visible = has_free_hands
	_horn.get_child(0).set(&"scale", Vector3.ONE * maxf(weight, 0.01) * (1.0 + 0.3 * toot))
	_lift_hat(weight, toot)
	if has_free_hands:
		_raise_arm([&"upper_arm_r", &"forearm_r"], ELBOWS[0], HANDS[0], weight)
		_raise_arm([&"upper_arm_l", &"forearm_l"], ELBOWS[1], HANDS[1], weight)


func _lift_hat(weight: float, toot: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var hat: int = skeleton.find_bone(&"HatBone")
	skeleton.set_bone_pose_position(hat, skeleton.get_bone_pose_position(hat)
			+ Vector3.UP * (HAT_LIFT_M * weight + HAT_HOP_M * toot))
	skeleton.set_bone_pose_rotation(hat, skeleton.get_bone_pose_rotation(hat)
			* Quaternion(Vector3.FORWARD, HAT_TILT_RAD * weight))


## Along with the chest, however the wizard leans.
func _raise_arm(bones: Array[StringName], elbow: Vector3, hand: Vector3, weight: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var chest: int = skeleton.find_bone(&"chest")
	var moved: Transform3D = (skeleton.get_bone_global_pose(chest)
			* skeleton.get_bone_global_rest(chest).affine_inverse())
	var ends: Array[Vector3] = [moved * elbow, moved * hand]
	for link: int in bones.size():
		var bone: int = skeleton.find_bone(bones[link])
		var pose: Transform3D = skeleton.get_bone_global_pose(bone)
		var turn: Quaternion = Quaternion(pose.basis.y.normalized(),
				pose.origin.direction_to(ends[link]))
		pose.basis = Basis(Quaternion.IDENTITY.slerp(turn, weight)) * pose.basis
		skeleton.set_bone_global_pose(bone, pose)

class_name MannequinPoses
extends RefCounted
## What the mannequin may be caught in: a posed thing that no one posed like that. Each is one
## stride with a foot on the floor, and something in it is wrong for a body: the head hangs or
## faces the other way, a forearm dangles from a raised elbow, the chest bends to one side.
## They come in turn, by the number of the step, so every computer shows the same one.
##
## Degrees about the axes of the model as it stands, X to its right and -Z ahead: X lifts a
## limb ahead, Y turns to its left, Z swings what hangs to its right. What is left out is at
## rest. The feet are not here, because they level themselves (MannequinVisual).

## How it stood in the shop window.
const SHOP: Dictionary[StringName, Vector3] = {
	&"spine": Vector3(0.0, -10.0, 4.0), &"head": Vector3(4.0, 30.0, -14.0),
	&"arm_l_upper": Vector3(-14.0, 0.0, -24.0), &"arm_l_lower": Vector3(38.0, 0.0, 62.0),
	&"arm_r_upper": Vector3(64.0, 0.0, 14.0), &"arm_r_lower": Vector3(18.0, 0.0, 10.0),
	&"leg_l_upper": Vector3(10.0, 0.0, -4.0), &"leg_l_lower": Vector3(-18.0, 0.0, 0.0),
}
## The left leg leads in the even ones, and the right leg in the others.
const STRIDES: Array[Dictionary] = [
	# Creeps with the knee high, the forearms hanging from its elbows as if from strings.
	{
		&"spine": Vector3(-14.0, 0.0, 0.0), &"head": Vector3(16.0, 0.0, 42.0),
		&"arm_l_upper": Vector3(72.0, 0.0, -30.0), &"arm_l_lower": Vector3(-112.0, 0.0, 0.0),
		&"arm_r_upper": Vector3(50.0, 0.0, 24.0), &"arm_r_lower": Vector3(-96.0, 0.0, 0.0),
		&"leg_l_upper": Vector3(64.0, 0.0, 0.0), &"leg_l_lower": Vector3(-78.0, 0.0, 0.0),
		&"leg_r_upper": Vector3(-10.0, 0.0, 0.0), &"leg_r_lower": Vector3(-6.0, 0.0, 0.0),
	},
	# Walks one way with its face to the other.
	{
		&"spine": Vector3(-4.0, 26.0, 0.0), &"head": Vector3(-6.0, 128.0, 10.0),
		&"arm_l_upper": Vector3(-34.0, 0.0, -12.0), &"arm_l_lower": Vector3(-30.0, 0.0, 0.0),
		&"arm_r_upper": Vector3(30.0, 0.0, 8.0), &"arm_r_lower": Vector3(-40.0, 0.0, 0.0),
		&"leg_r_upper": Vector3(34.0, 0.0, 0.0), &"leg_r_lower": Vector3(-8.0, 0.0, 0.0),
		&"leg_l_upper": Vector3(-28.0, 0.0, 0.0), &"leg_l_lower": Vector3(-20.0, 0.0, 0.0),
	},
	# Broken at the waist to one side, with an arm straight up.
	{
		&"spine": Vector3(-6.0, 0.0, -30.0), &"head": Vector3(0.0, -12.0, -36.0),
		&"arm_l_upper": Vector3(168.0, 0.0, 16.0), &"arm_l_lower": Vector3(-38.0, 0.0, 0.0),
		&"arm_r_upper": Vector3(4.0, 0.0, 34.0), &"arm_r_lower": Vector3(-44.0, 0.0, 0.0),
		&"leg_l_upper": Vector3(30.0, 0.0, -6.0), &"leg_l_lower": Vector3(-12.0, 0.0, 0.0),
		&"leg_r_upper": Vector3(-26.0, 0.0, 6.0), &"leg_r_lower": Vector3(-26.0, 0.0, 0.0),
	},
	# Folded over, its hands at its chest, and looks up from under.
	{
		&"spine": Vector3(-44.0, 0.0, 0.0), &"head": Vector3(52.0, 14.0, -12.0),
		&"arm_l_upper": Vector3(34.0, 0.0, 10.0), &"arm_l_lower": Vector3(78.0, 0.0, 26.0),
		&"arm_r_upper": Vector3(22.0, 0.0, -10.0), &"arm_r_lower": Vector3(92.0, 0.0, -26.0),
		&"leg_r_upper": Vector3(74.0, 0.0, 0.0), &"leg_r_lower": Vector3(-96.0, 0.0, 0.0),
		&"leg_l_upper": Vector3(8.0, 0.0, 0.0), &"leg_l_lower": Vector3(-22.0, 0.0, 0.0),
	},
	# One leg crosses before the other and the chest turns from the hips.
	{
		&"spine": Vector3(-2.0, -46.0, 8.0), &"head": Vector3(0.0, 62.0, 48.0),
		&"arm_l_upper": Vector3(-46.0, 0.0, -36.0), &"arm_l_lower": Vector3(20.0, 0.0, 60.0),
		&"arm_r_upper": Vector3(-20.0, 0.0, 70.0), &"arm_r_lower": Vector3(-60.0, 0.0, 0.0),
		&"leg_l_upper": Vector3(26.0, 0.0, 16.0), &"leg_l_lower": Vector3(-14.0, 0.0, 0.0),
		&"leg_r_upper": Vector3(-18.0, 0.0, -8.0), &"leg_r_lower": Vector3(-24.0, 0.0, 0.0),
	},
	# A long lunge, arms out like a scarecrow and the head fallen back.
	{
		&"spine": Vector3(6.0, 12.0, 12.0), &"head": Vector3(46.0, 0.0, -22.0),
		&"arm_l_upper": Vector3(0.0, 0.0, -78.0), &"arm_l_lower": Vector3(-64.0, 0.0, 70.0),
		&"arm_r_upper": Vector3(0.0, 0.0, 78.0), &"arm_r_lower": Vector3(-64.0, 0.0, -70.0),
		&"leg_r_upper": Vector3(50.0, 0.0, 0.0), &"leg_r_lower": Vector3(-46.0, 0.0, 0.0),
		&"leg_l_upper": Vector3(-36.0, 0.0, 0.0), &"leg_l_lower": Vector3(-16.0, 0.0, 0.0),
	},
]
const ARMS: Array[StringName] = [&"arm_l_upper", &"arm_r_upper", &"arm_l_lower", &"arm_r_lower"]
## With somebody to catch, one hand is always ahead of the other.
const UNEVEN: float = 16.0


## Halfway from the pose before this step to its own. reach is 1 with both arms out_deg up.
static func at(step: int, share: float, reach: float, out_deg: float) -> Dictionary[StringName, Vector3]:
	var from: Dictionary = SHOP if step == 0 else STRIDES[(step - 1) % STRIDES.size()]
	var to: Dictionary = STRIDES[step % STRIDES.size()]
	var pose: Dictionary[StringName, Vector3] = {}
	for bone: StringName in from.keys() + to.keys():
		var first: Vector3 = from.get(bone, Vector3.ZERO)
		var last: Vector3 = to.get(bone, Vector3.ZERO)
		pose[bone] = first.lerp(last, share)
	var ahead: float = lerpf(-UNEVEN, UNEVEN, share) * (1.0 if step % 2 == 0 else -1.0)
	var out: Array[Vector3] = [Vector3(out_deg - ahead, 0.0, 6.0), Vector3(out_deg + ahead, 0.0, -6.0),
			Vector3.ZERO, Vector3.ZERO]
	for arm: int in ARMS.size():
		pose[ARMS[arm]] = pose[ARMS[arm]].lerp(out[arm], reach)
	return pose

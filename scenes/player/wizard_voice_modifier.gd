class_name WizardVoiceModifier
extends SkeletonModifier3D
## Hat and beard shake with the player's voice (GDD 3.6), so a shout can be read with
## the sound off. Runs after the springs of WizardSecondaryModifier and adds to them:
## a spring that slow would swallow the shake.
##
## Tree: Skeleton3D > WizardVoiceModifier

## Per second. It grows at once and dies slower, or it would blink between syllables.
const RISE: float = 30.0
const FALL: float = 8.0

## How loud (RMS) the player is being heard now.
var loudness: float = 0.0

var _data: WizardLifeData = load(WizardLifeRig.LIFE_DATA_PATH) as WizardLifeData
var _strength: float = 0.0
var _time: float = 0.0


## Without its model the wizard is a greybox with no bones, and nothing shakes.
static func wear(visual: WizardVisual) -> WizardVoiceModifier:
	var modifier: WizardVoiceModifier = WizardVoiceModifier.new()
	var skeleton: Skeleton3D = visual.get_skeleton()
	(skeleton if skeleton != null else visual as Node3D).add_child(modifier)
	return modifier


func _process_modification() -> void:
	var delta: float = get_process_delta_time()
	var target: float = clampf(loudness / _data.voice_shout_rms, 0.0, 1.0)
	_strength = move_toward(_strength, target, delta * (RISE if target > _strength else FALL))
	if _strength == 0.0:
		return
	_time += delta
	# The beard only swings outwards: inwards is the wizard's own belly.
	_pitch(&"BeardBone", _data.voice_beard_deg * (0.5 + 0.5 * sin(_time * TAU * _data.voice_beard_hz)))
	_pitch(&"HatBone", _data.voice_hat_deg * sin(_time * TAU * _data.voice_hat_hz))


func _pitch(bone_name: StringName, degrees: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var bone: int = skeleton.find_bone(bone_name)
	var axis: Vector3 = skeleton.get_bone_global_rest(bone).basis.inverse() * Vector3.RIGHT
	skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone)
			* Quaternion(axis.normalized(), deg_to_rad(degrees * _strength)))

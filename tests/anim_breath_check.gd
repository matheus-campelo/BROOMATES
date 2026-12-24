extends SceneTree
## Conferencia do WizardBreathModifier: monta um Skeleton3D sintetico com
## os ossos do rig, amostra 8s de idle parado (pose resetada a cada passo,
## como o AnimationPlayer faz) e mede a amplitude de chest/hips/cabeca.
## Tambem confere que correndo a amplitude cai e sentado a respiracao fica.
## Uso: godot --headless --path . --script tests/anim_breath_check.gd

const BONES: Array[String] = ["hips", "spine", "chest", "neck", "HeadBone",
	"upper_arm_r", "forearm_r", "hand_r", "upper_arm_l", "forearm_l", "hand_l",
	"thigh_r", "thigh_l"]


func _initialize() -> void:
	var skeleton: Skeleton3D = Skeleton3D.new()
	root.add_child(skeleton)
	for i: int in BONES.size():
		skeleton.add_bone(BONES[i])
		if i > 0:
			skeleton.set_bone_parent(i, i - 1)
		skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, 0.0)))
	var modifier: WizardBreathModifier = WizardBreathModifier.new()
	skeleton.add_child(modifier)
	modifier.setup(skeleton, WizardLifeData.new(), 0.0)
	var idle: Dictionary = _sample(skeleton, modifier, Vector3.ZERO, 0.0, true, 0, false, false)
	print("IDLE  chest_deg=%.2f hips_x_m=%.4f hips_y_m=%.4f head_deg=%.2f" % [
		idle["chest"], idle["hips_x"], idle["hips_y"], idle["head"]])
	var run: Dictionary = _sample(skeleton, modifier, Vector3(0.0, 0.0, -7.0), 7.0,
		true, 0, false, false)
	print("RUN   chest_deg=%.2f hips_x_m=%.4f head_deg=%.2f" % [
		run["chest"], run["hips_x"], run["head"]])
	var seated: Dictionary = _sample(skeleton, modifier, Vector3.ZERO, 0.0,
		true, 0, true, false)
	print("SEAT  chest_deg=%.2f hips_x_m=%.4f head_deg=%.2f" % [
		seated["chest"], seated["hips_x"], seated["head"]])
	var ok: bool = idle["chest"] > 1.0 and idle["chest"] < 6.0 \
		and idle["hips_x"] > 0.01 and idle["hips_x"] < 0.08 \
		and idle["head"] > 4.0 and idle["head"] < 30.0 \
		and run["hips_x"] < idle["hips_x"] * 0.35 \
		and seated["chest"] > 0.8 and seated["hips_x"] < 0.004
	print("BREATH_CHECK: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)


func _sample(skeleton: Skeleton3D, modifier: WizardBreathModifier, velocity: Vector3,
		speed: float, grounded: bool, hold: int, seated: bool, tumbled: bool) -> Dictionary:
	modifier.feed_motion(velocity, 0.0, speed, grounded, hold, seated, tumbled)
	# Converge os pesos suavizados antes de medir.
	for warm: int in 240:
		_reset_pose(skeleton)
		modifier._process_modification()
	var chest_min: float = 999.0
	var chest_max: float = -999.0
	var head_min: float = 999.0
	var head_max: float = -999.0
	var hips_x_min: float = 999.0
	var hips_x_max: float = -999.0
	var hips_y_min: float = 999.0
	var hips_y_max: float = -999.0
	var chest_idx: int = skeleton.find_bone("chest")
	var head_idx: int = skeleton.find_bone("HeadBone")
	var hips_idx: int = skeleton.find_bone("hips")
	for step: int in 481:  # 8s a 60Hz
		_reset_pose(skeleton)
		modifier._process_modification()
		var chest_deg: float = rad_to_deg(skeleton.get_bone_pose_rotation(chest_idx).get_angle())
		var head_deg: float = rad_to_deg(skeleton.get_bone_pose_rotation(head_idx).get_angle())
		var hips_pos: Vector3 = skeleton.get_bone_pose_position(hips_idx)
		chest_min = minf(chest_min, chest_deg)
		chest_max = maxf(chest_max, chest_deg)
		head_min = minf(head_min, head_deg)
		head_max = maxf(head_max, head_deg)
		hips_x_min = minf(hips_x_min, hips_pos.x)
		hips_x_max = maxf(hips_x_max, hips_pos.x)
		hips_y_min = minf(hips_y_min, hips_pos.y)
		hips_y_max = maxf(hips_y_max, hips_pos.y)
	return {"chest": chest_max - chest_min, "head": head_max - head_min,
		"hips_x": hips_x_max - hips_x_min, "hips_y": hips_y_max - hips_y_min}


func _reset_pose(skeleton: Skeleton3D) -> void:
	for i: int in skeleton.get_bone_count():
		skeleton.set_bone_pose_position(i, skeleton.get_bone_rest(i).origin)
		skeleton.set_bone_pose_rotation(i, Quaternion.IDENTITY)

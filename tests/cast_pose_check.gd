extends SceneTree # seconds: 5 # green: ^CAST POSES PASS$
## Issue 114: the four spells must read as different gestures even without effects or sound.

const WIZARD: PackedScene = preload("res://scenes/player/wizard_player.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var caster: WizardPlayer = WIZARD.instantiate() as WizardPlayer
	root.add_child(caster)
	var rig: Skeleton3D = (caster.get_node(^"VisualRoot") as WizardVisual).get_skeleton()
	var poses: Dictionary[StringName, PackedVector3Array] = {}
	var failed: bool = false
	for spell: SpellData in SpellSync.SPELLS:
		rig.reset_bone_poses()
		WizardCast.perform(caster, spell.id, VfxEffect.DEFAULT_TUNING)
		var cast: WizardCast = rig.get_node(^"WizardCast")
		# At a fifth of a second all four spells are still on screen.
		cast._process(0.2)
		cast._process_modification()
		var pose: PackedVector3Array = []
		for arm: StringName in [&"upper_arm_l", &"upper_arm_r", &"forearm_l", &"forearm_r"]:
			pose.append(rig.get_bone_global_pose(rig.find_bone(arm)).basis.y.normalized())
		for previous: StringName in poses:
			var widest: float = 0.0
			for index: int in pose.size():
				widest = maxf(widest, pose[index].angle_to(poses[previous][index]))
			if widest < deg_to_rad(30.0):
				printerr("%s and %s: arms differ by only %.1f degrees" % [
						previous, spell.id, rad_to_deg(widest)])
				failed = true
		poses[spell.id] = pose
	if failed:
		quit(1)
	else:
		print("CAST POSES PASS")
		root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)

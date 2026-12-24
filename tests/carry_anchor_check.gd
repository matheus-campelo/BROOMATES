extends SceneTree
## Prova da ancora do carry: orbitar a camera 360 graus nao pode girar a
## caixa pra tras do torso; item fica a frente do facing do personagem.

const GAME_WORLD_SCENE: PackedScene = preload("res://scenes/main/game_world.tscn")


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	var world: Node3D = GAME_WORLD_SCENE.instantiate() as Node3D
	root.add_child(world)
	await process_frame
	await physics_frame
	var wizard: Node3D = world.get_node("WizardPlayer") as Node3D
	var visual: Node3D = wizard.get_node("VisualRoot") as Node3D
	var hands: PlayerHands = wizard.get_node("HandsController") as PlayerHands
	var camera_rig: ThirdPersonCamera = wizard.get_node("CameraRig") as ThirdPersonCamera
	var failures: int = 0
	for box_name: String in ["TestLightBox", "TestHeavyCrate"]:
		var box: RigidBody3D = world.get_node(box_name) as RigidBody3D
		hands.grab_body(box)
		for settle: int in 30:
			await physics_frame
		var max_angle_deg: float = 0.0
		for step: int in 72:
			camera_rig.apply_look_delta(TAU / 72.0, 0.0)
			await physics_frame
			await physics_frame
			var forward: Vector3 = -visual.global_basis.z
			forward.y = 0.0
			var to_box: Vector3 = box.global_position - wizard.global_position
			to_box.y = 0.0
			if to_box.length() > 0.01:
				var angle_deg: float = rad_to_deg(forward.normalized().angle_to(to_box.normalized()))
				max_angle_deg = maxf(max_angle_deg, angle_deg)
		print("CARRY %s max_angle_deg=%.2f dist=%.2f" % [box_name, max_angle_deg,
			Vector2(box.global_position.x - wizard.global_position.x,
				box.global_position.z - wizard.global_position.z).length()])
		if max_angle_deg > 20.0:
			failures += 1
		hands.force_drop()
		await physics_frame
	print("CARRY_ANCHOR: %s" % ("PASS" if failures == 0 else "FAIL"))
	quit(0 if failures == 0 else 1)

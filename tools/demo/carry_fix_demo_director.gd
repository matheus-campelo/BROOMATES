extends SceneTree
## Clipe de prova da ancora do carry: orbita 360 da camera carregando
## caixa leve e pesada; a caixa fica a frente do torso o tempo todo.

const WORLD: PackedScene = preload("res://scenes/main/game_world.tscn")


func _initialize() -> void:
	call_deferred(&"_run")


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _run() -> void:
	var world: Node3D = WORLD.instantiate() as Node3D
	root.add_child(world)
	await _frames(30)
	var p1: WizardPlayer = world.get_node("WizardPlayer") as WizardPlayer
	var cam: ThirdPersonCamera = p1.get_node("CameraRig") as ThirdPersonCamera
	var hands: PlayerHands = p1.get_node("HandsController") as PlayerHands
	var light: RigidBody3D = world.get_node("TestLightBox") as RigidBody3D
	var heavy: RigidBody3D = world.get_node("TestHeavyCrate") as RigidBody3D
	p1.global_position = Vector3(0.0, 0.1, 9.0)
	p1.velocity = Vector3.ZERO
	light.global_position = Vector3(0.0, 0.5, 7.8)
	heavy.global_position = Vector3(3.0, 0.6, 9.0)
	await _frames(20)
	cam.set_inspect_zoom(true)
	for box: RigidBody3D in [light, heavy]:
		hands.grab_body(box)
		await _frames(45)
		for step: int in 480:
			cam.apply_look_delta(TAU / 480.0, 0.0)
			await physics_frame
		await _frames(30)
		hands.force_drop()
		await _frames(30)
	quit(0)

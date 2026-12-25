class_name VfxCameraCheck
extends RefCounted
## Checks de CameraJuice/dono unico (extraido de vfx_headless_check.gd
## pelo teto de linhas): shake/FOV decaem e restauram, unbind limpa e,
## sob o rig, so o ThirdPersonCamera escreve na Camera3D.

var _root: Window = null
var _check_cb: Callable = Callable()


func run(root: Window, check_cb: Callable) -> void:
	_root = root
	_check_cb = check_cb
	_test_camera_juice()
	_test_single_owner()
	_test_shake_switched_off()


func _check(condition: bool, label: String) -> void:
	_check_cb.call(condition, label)


func _test_camera_juice() -> void:
	var camera: Camera3D = Camera3D.new()
	camera.fov = 70.0
	_root.add_child(camera)
	var juice: CameraJuice = CameraJuice.new()
	camera.add_child(juice)  # bind automatico pelo pai
	_check(juice.is_bound(), "CameraJuice liga sozinho como filho da camera")
	juice.add_shake(0.8)
	juice.kick_fov(4.0)
	juice.set_fov_boost(7.0)
	for step: int in 6:
		juice._process(0.05)
	_check(camera.fov > 72.0, "FOV kick+boost aplicado (%.1f)" % camera.fov)
	_check(absf(camera.h_offset) + absf(camera.v_offset) > 0.0, "shake desloca h/v_offset")
	juice.set_fov_boost(0.0)
	for step: int in 80:
		juice._process(0.05)
	_check(absf(camera.fov - 70.0) < 0.05 and camera.h_offset == 0.0
			and camera.v_offset == 0.0 and juice.get_trauma() == 0.0,
			"shake/FOV decaem e restauram a camera")
	juice.add_shake(0.5)
	juice.unbind()
	_check(camera.fov == 70.0 and not juice.is_bound(), "unbind restaura e desliga")
	camera.queue_free()
## DONO UNICO: sob o rig, so o ThirdPersonCamera escreve na Camera3D;
## o juice soma shake/FOV sobre o alvo de enquadramento do modo.
func _test_single_owner() -> void:
	var rig: ThirdPersonCamera = ThirdPersonCamera.new()
	var arm: SpringArm3D = SpringArm3D.new()
	arm.name = "SpringArm3D"
	var camera: Camera3D = Camera3D.new()
	camera.name = "Camera3D"
	arm.add_child(camera)
	rig.add_child(arm)
	_root.add_child(rig)
	var juice: CameraJuice = CameraJuice.new()
	_root.add_child(juice)
	juice.bind(camera)
	_check(juice.is_rig_owned() and rig.get_juice_contributor() == juice, "dono unico: juice registrado como contribuinte do rig")
	_check(not juice.is_processing(), "dono unico: juice nao processa/escreve sozinho")
	camera.fov = 50.0
	juice.add_shake(0.8)
	juice.set_fov_boost(6.0)
	juice._process(0.016)
	_check(camera.fov == 50.0 and camera.h_offset == 0.0, "dono unico: _process do juice nao toca a camera do rig")
	rig.set_mode(ThirdPersonCamera.Mode.SPRINT)  # alvo 78 graus
	for step: int in 90: rig._process(1.0 / 60.0)
	_check(camera.fov > 80.0, "juice soma sobre o alvo do modo (fov %.1f > 78+boost)" % camera.fov)
	juice.set_fov_boost(0.0)
	for step: int in 90: rig._process(1.0 / 60.0)
	_check(absf(camera.fov - 78.0) < 0.6 and absf(camera.h_offset) < 0.001, "sem juice ativo, camera volta ao alvo do rig (%.1f)" % camera.fov)
	juice.unbind()
	rig.queue_free()
	juice.queue_free()


## Intent: docs/PROGRESS.md M2.7d, "toggle em user://settings.cfg [...] desligável
## (acessibilidade)", with the file as docs/CONTRACTS.md 8 has it.
func _test_shake_switched_off() -> void:
	var own: String = SettingsFile.path
	SettingsFile.path = "user://vfx_check_%d.cfg" % OS.get_process_id()
	for choice: String in ["true", "false"]:
		var file: FileAccess = FileAccess.open(SettingsFile.path, FileAccess.WRITE)
		file.store_string("[accessibility]\n\ncamera_shake=%s\n" % choice)
		file.close()
		var camera: Camera3D = Camera3D.new()
		camera.fov = 70.0
		_root.add_child(camera)
		var juice: CameraJuice = CameraJuice.new()
		camera.add_child(juice)
		juice.add_shake(1.0)
		juice.kick_fov(4.0)
		var moved: float = 0.0
		var widest: float = 0.0
		for step: int in 6:
			juice._process(0.05)
			moved += absf(camera.h_offset) + absf(camera.v_offset) + absf(camera.rotation.z)
			widest = maxf(widest, camera.fov)
		_check((moved > 0.0) == (choice == "true") and widest > 71.0,
				"camera_shake=%s: a hit moves the camera by %.3f, and its FOV kick stays" % [choice, moved])
		camera.queue_free()
	DirAccess.remove_absolute(SettingsFile.path)
	SettingsFile.path = own

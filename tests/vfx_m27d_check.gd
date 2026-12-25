extends SceneTree
## Headless check for M2.7d: vfx_broom_turbo, vfx_altar_channel,
## VfxDirector.bind_altar (duck-typed), SquashStretch (without touching
## CollisionShape3D), and AccessibilitySettings + CameraJuice shake toggle.
## Run: godot --headless --path . --script res://tests/vfx_m27d_check.gd

const TURBO_SCENE: PackedScene = preload("res://scenes/vfx/vfx_broom_turbo.tscn")
const ALTAR_SCENE: PackedScene = preload("res://scenes/vfx/vfx_altar_channel.tscn")
const DIRECTOR_SCENE: PackedScene = preload("res://scenes/vfx/vfx_director.tscn")

var _passed: int = 0
var _failed: int = 0
var _temp_cfg: String = "user://vfx_m27d_settings.cfg"


class AltarStub:
	extends Node3D
	signal channel_started(altar: Node3D)
	signal channel_progress(altar: Node3D, ratio: float)
	signal channel_completed(altar: Node3D, spell: Variant)
	signal channel_cancelled(altar: Node3D)


class WizardStub:
	extends Node3D
	var velocity: Vector3 = Vector3.ZERO
	var on_floor: bool = true
	func is_grounded() -> bool:
		return on_floor


func _init() -> void:
	call_deferred(&"_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS: %s" % msg)
	else:
		_failed += 1
		printerr("FAIL: %s" % msg)


func _remove_cfg() -> void:
	var abs_path: String = ProjectSettings.globalize_path(_temp_cfg)
	if FileAccess.file_exists(abs_path):
		DirAccess.remove_absolute(abs_path)


func _run() -> void:
	var old_access: String = AccessibilitySettings.file_path
	var old_voice: String = VoiceSettings.file_path
	AccessibilitySettings.file_path = _temp_cfg
	VoiceSettings.file_path = _temp_cfg
	_remove_cfg()

	await _test_broom_turbo_vfx()
	await _test_altar_channel_and_director_bind()
	await _test_squash_stretch_keeps_collider()
	await _test_camera_shake_accessibility_toggle()

	_remove_cfg()
	AccessibilitySettings.file_path = old_access
	VoiceSettings.file_path = old_voice
	await process_frame
	print("VFX M27D SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_broom_turbo_vfx() -> void:
	var turbo: BroomTurboVfx = TURBO_SCENE.instantiate() as BroomTurboVfx
	root.add_child(turbo)
	await process_frame
	_check(turbo is TurboTrail, "BroomTurboVfx extends TurboTrail")
	_check(turbo.particle_budget() <= 64, "BroomTurboVfx budget <= 64 (%d)" % turbo.particle_budget())
	for child: Node in turbo.get_children():
		var emitter: GPUParticles3D = child as GPUParticles3D
		if emitter != null:
			_check(emitter.amount <= 48, "BroomTurboVfx/%s amount <= 48" % emitter.name)
	turbo.set_turbo(true, 0.9)
	turbo.set_speed_ratio(0.9)
	_check(turbo.is_playing() and turbo.is_smoke_emitting() and turbo.speedlines_emitting(),
			"BroomTurboVfx activates trail, smoke and speedlines")
	turbo.stop()
	_check(not turbo.is_playing() and not turbo.is_smoke_emitting(),
			"BroomTurboVfx.stop turns off all emitters")
	turbo.queue_free()
	await process_frame


func _test_altar_channel_and_director_bind() -> void:
	var altar: AltarStub = AltarStub.new()
	root.add_child(altar)
	var director: VfxDirector = DIRECTOR_SCENE.instantiate() as VfxDirector
	root.add_child(director)
	var vfx: AltarChannelVfx = director.bind_altar(altar)
	await process_frame
	_check(vfx != null, "VfxDirector.bind_altar attaches AltarChannelVfx")
	_check(vfx.particle_budget() <= 64, "AltarChannelVfx budget <= 64 (%d)" % vfx.particle_budget())
	var motes: GPUParticles3D = vfx.get_node(^"SpiralMotes") as GPUParticles3D
	_check(motes != null and motes.amount <= 36, "SpiralMotes amount <= 36")
	altar.channel_started.emit(altar)
	_check(vfx.is_playing(), "channel_started starts AltarChannelVfx")
	altar.channel_progress.emit(altar, 0.65)
	_check(is_equal_approx(vfx.get_progress(), 0.65), "channel_progress updates ratio")
	altar.channel_cancelled.emit(altar)
	_check(not vfx.is_playing(), "channel_cancelled stops AltarChannelVfx")
	altar.channel_started.emit(altar)
	altar.channel_completed.emit(altar, null)
	var burst: GPUParticles3D = vfx.get_node(^"Burst") as GPUParticles3D
	_check(burst != null and burst.emitting, "channel_completed fires one-shot Burst")
	director.queue_free()
	altar.queue_free()
	await process_frame


func _test_squash_stretch_keeps_collider() -> void:
	var wizard: WizardStub = WizardStub.new()
	var visual: Node3D = Node3D.new()
	visual.name = "VisualRoot"
	wizard.add_child(visual)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.name = "CollisionShape3D"
	wizard.add_child(collider)
	var director: VfxDirector = DIRECTOR_SCENE.instantiate() as VfxDirector
	root.add_child(wizard)
	root.add_child(director)
	director.bind_wizard(wizard)
	await process_frame
	var squash: SquashStretch = visual.get_node_or_null(^"SquashStretch") as SquashStretch
	_check(squash != null, "bind_wizard attaches SquashStretch to VisualRoot")
	wizard.on_floor = false
	wizard.velocity = Vector3(0.0, 5.5, 0.0)
	director._physics_process(0.016)
	_check(visual.scale.y > 1.05 and visual.scale.x < 0.95, "jump stretches VisualRoot")
	_check(collider.scale == Vector3.ONE, "CollisionShape3D stays Vector3.ONE on jump")
	wizard.on_floor = false
	wizard.velocity = Vector3(0.0, -9.0, 0.0)
	director._physics_process(0.016)
	wizard.on_floor = true
	wizard.velocity = Vector3.ZERO
	director._physics_process(0.016)
	_check(visual.scale.y < 0.92 and visual.scale.x > 1.08, "landing squashes VisualRoot")
	_check(collider.scale == Vector3.ONE, "CollisionShape3D stays Vector3.ONE on land")
	for _i: int in 40:
		squash._process(0.016)
	_check(visual.scale.distance_to(Vector3.ONE) < 0.01, "SquashStretch returns to Vector3.ONE")
	director.queue_free()
	wizard.queue_free()
	await process_frame


func _test_camera_shake_accessibility_toggle() -> void:
	var vs: VoiceSettings = VoiceSettings.new()
	vs.push_to_talk = true
	vs.save()
	AccessibilitySettings.set_camera_shake_enabled(false)
	var reloaded_voice: VoiceSettings = VoiceSettings.new()
	_check(reloaded_voice.push_to_talk, "[voice] preserved when saving camera_shake_enabled")
	_check(not AccessibilitySettings.is_camera_shake_enabled(), "camera_shake_enabled=false saved")
	var cam: Camera3D = Camera3D.new()
	var juice: CameraJuice = CameraJuice.new()
	root.add_child(cam)
	root.add_child(juice)
	await process_frame
	juice.bind(cam)
	juice.add_shake(1.0)
	var sample: Vector4 = juice.sample_juice(0.016)
	_check(juice.get_trauma() == 0.0 and sample.x == 0.0 and sample.y == 0.0 and sample.z == 0.0,
			"disabled camera shake forces trauma and offsets to 0.0")
	_check(cam.h_offset == 0.0 and cam.v_offset == 0.0 and cam.rotation.z == 0.0,
			"Camera3D offsets stay 0.0 when shake disabled")
	juice.set_shake_enabled(true)
	juice.add_shake(0.8)
	var active_sample: Vector4 = juice.sample_juice(0.016)
	_check(juice.get_trauma() > 0.0 and (absf(active_sample.x) > 0.0 or absf(active_sample.y) > 0.0),
			"re-enabling camera shake restores trauma offsets")
	juice.queue_free()
	cam.queue_free()
	await process_frame

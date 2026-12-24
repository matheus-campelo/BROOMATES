class_name GraphicsPresetTests
extends RefCounted
## The low preset turns off what costs most, in every mood (AGENTS.md section 5),
## and the test scene switches to the cold storage (docs/PROGRESS.md, M2.7b).

const Look: GDScript = preload("res://scenes/main/graphics_preset.gd")
const TEST_SCENE: PackedScene = preload("res://scenes/vehicles/broom_test.tscn")
const COLD: Environment = preload("res://assets/environments/cold_storage_env.tres")
const WARM: Environment = preload("res://assets/environments/base_world_env.tres")

var _check: Callable


func run(arena: Node3D, check: Callable) -> void:
	_check = check
	_test_presets(arena)
	var scene: Node3D = TEST_SCENE.instantiate() as Node3D
	arena.add_sibling(scene)
	_test_moods(scene)
	scene.free()


func _test_presets(world: Node3D) -> void:
	var sun: DirectionalLight3D = world.get_node(^"Sun") as DirectionalLight3D
	var viewport: Viewport = world.get_viewport()
	world.call(&"apply_preset", Look.Preset.LOW)
	_check_costs(world, "the arena in LOW", false)
	_check.call(_environment(world).fog_enabled, false, "LOW turns the arena's fog off")
	_check.call(sun.shadow_enabled, false, "LOW turns the sun's shadow off")
	_check.call(viewport.msaa_3d, Viewport.MSAA_DISABLED, "LOW has no MSAA")
	_check.call(viewport.screen_space_aa, Viewport.SCREEN_SPACE_AA_DISABLED, "LOW has no SMAA")
	_check.call(viewport.scaling_3d_scale < 1.0, true, "LOW lowers the render scale")
	world.call(&"apply_preset", Look.Preset.MEDIUM)
	_check_costs(world, "the arena in MEDIUM", true)
	_check.call(sun.shadow_enabled, true, "MEDIUM brings the sun's shadow back")
	_check.call(viewport.msaa_3d, Viewport.MSAA_DISABLED, "MEDIUM has no MSAA besides SMAA")
	_check.call(viewport.screen_space_aa, Viewport.SCREEN_SPACE_AA_SMAA, "MEDIUM has SMAA")
	_check.call(viewport.scaling_3d_scale, 1.0, "MEDIUM renders at full scale")


func _test_moods(scene: Node3D) -> void:
	var sun: DirectionalLight3D = scene.get_node(^"Sun") as DirectionalLight3D
	scene.set(&"mood", Look.Mood.COLD)
	_check.call(_environment(scene), COLD, "The test scene switches to the cold storage")
	_check.call(sun.visible, false, "No sun in the cold storage")
	scene.call(&"apply_preset", Look.Preset.LOW)
	_check_costs(scene, "the cold storage in LOW", false)
	_check.call(_environment(scene).background_color, COLD.background_color,
		"LOW keeps the dark of the cold storage")
	_check.call(_environment(scene).fog_enabled, true,
		"LOW keeps the plain fog of the cold storage, so nobody sees further in it")
	_check.call(sun.visible, false, "No sun in the cold storage in LOW")
	scene.call(&"apply_preset", Look.Preset.MEDIUM)
	scene.set(&"mood", Look.Mood.WARM)
	_check.call(_environment(scene), WARM, "The test scene goes back to the warm mood")
	_check.call(sun.visible, true, "The sun is back in the warm mood")


func _check_costs(world: Node3D, where: String, enabled: bool) -> void:
	var environment: Environment = _environment(world)
	_check.call(environment.ssao_enabled, enabled, "SSAO of %s" % where)
	_check.call(environment.volumetric_fog_enabled, enabled, "Volumetric fog of %s" % where)
	_check.call(environment.glow_enabled, enabled, "Glow of %s" % where)


func _environment(world: Node3D) -> Environment:
	return (world.get_node(^"WorldEnvironment") as WorldEnvironment).environment

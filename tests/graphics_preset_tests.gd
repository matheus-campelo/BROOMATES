class_name GraphicsPresetTests
extends RefCounted
## The low preset turns off what costs most, in every mood (AGENTS.md section 5), the high
## one keeps everything the medium one draws (docs/PROGRESS.md, M4.8a),
## and the test scene switches to the cold storage (docs/PROGRESS.md, M2.7b). Whoever
## nears the supermarket sees it in a light of its own (M2.7e, docs/ART_DIRECTION.md 3),
## which goes on through the modules behind the landing (M3.1). Inside the cold storage they
## are in its dark, without the sun and without the music (M3.3).

const Look: GDScript = preload("res://scenes/main/graphics_preset.gd")
const TEST_SCENE: PackedScene = preload("res://scenes/vehicles/broom_test.tscn")
const COLD: Environment = preload("res://assets/environments/cold_storage_env.tres")
const WARM: Environment = preload("res://assets/environments/base_world_env.tres")
const MARKET: Environment = preload("res://assets/environments/market_env.tres")
const BLACKOUT: Environment = preload("res://assets/environments/blackout_env.tres")
const COLD_ROOM: PackedScene = preload("res://scenes/world/modules/module_06_cold_storage.tscn")

var _check: Callable


func run(arena: Node3D, check: Callable) -> void:
	_check = check
	_test_presets(arena)
	var scene: Node3D = TEST_SCENE.instantiate() as Node3D
	arena.add_sibling(scene)
	_test_moods(scene)
	_test_way_to_market(scene)
	_test_cold_room(scene)
	scene.free()
	_test_market_changes()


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
	world.call(&"apply_preset", Look.Preset.HIGH)
	_check_costs(world, "the arena in HIGH", true)
	_check.call(sun.shadow_enabled, true, "HIGH has the sun's shadow")
	_check.call(viewport.screen_space_aa, Viewport.SCREEN_SPACE_AA_SMAA, "HIGH has SMAA")
	_check.call(viewport.scaling_3d_scale, 1.0, "HIGH renders at full scale")
	world.call(&"apply_preset", Look.Preset.LOW)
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
	scene.set(&"mood", Look.Mood.MARKET)
	_check.call(_environment(scene), MARKET, "The test scene switches to the supermarket")
	scene.call(&"apply_preset", Look.Preset.LOW)
	_check_costs(scene, "the supermarket in LOW", false)
	scene.call(&"apply_preset", Look.Preset.MEDIUM)
	scene.set(&"mood", Look.Mood.WARM)


## The light of the test scene is 1.15, and the supermarket's sun is 1.35 times stronger.
func _test_way_to_market(scene: Node3D) -> void:
	scene.set(&"open_sky", true)
	scene.call(&"apply_preset", Look.Preset.MEDIUM)
	var light: MarketLight = MarketLight.new()
	light.island = Node3D.new()
	light.add_child(light.island)
	scene.add_child(light)
	var before: Camera3D = scene.get_viewport().get_camera_3d()
	var camera: Camera3D = Camera3D.new()
	scene.add_child(camera)
	camera.make_current()
	for stop: Array in [[170.0, 0.6, 0.35, 1.15], [105.0, 0.51, 0.475, 1.35125], [40.0, 0.42, 0.6, 1.5525],
			[-110.0, 0.42, 0.6, 1.5525]]:
		camera.global_position = Vector3(0.0, 0.0, stop[0])
		light._process(0.0)
		var environment: Environment = _environment(scene)
		var seen: Vector3 = Vector3(environment.ambient_light_energy, environment.glow_intensity,
				(scene.get_node(^"Sun") as DirectionalLight3D).light_energy)
		_check.call(seen.is_equal_approx(Vector3(stop[1], stop[2], stop[3])), true,
				"Ambient, glow and sun %d m before the landing: %s" % [stop[0], seen])
	_check.call(is_equal_approx(WARM.ambient_light_energy, 0.6), true, "The home island's own light is left as it was")
	if before != null:
		before.make_current()


## Through the south doorway of the room, which stands turned, and back out of it.
func _test_cold_room(scene: Node3D) -> void:
	var room: Node3D = COLD_ROOM.instantiate() as Node3D
	scene.add_child(room)
	room.position = Vector3(0.0, 0.0, -80.0)
	room.rotation.y = PI * 0.5
	var light: MarketLight = scene.find_children("*", "MarketLight", true, false)[0] as MarketLight
	var crossed: Array[bool] = []
	light.cold_changed.connect(crossed.append)
	var before: Camera3D = scene.get_viewport().get_camera_3d()
	var camera: Camera3D = Camera3D.new()
	scene.add_child(camera)
	camera.make_current()
	for preset: int in [Look.Preset.MEDIUM, Look.Preset.LOW]:
		scene.call(&"apply_preset", preset)
		crossed.clear()
		for stop: Array in [[9.0, false], [7.75, false], [7.0, true], [7.75, true], [8.5, false]]:
			camera.global_position = room.to_global(Vector3(0.0, 2.0, stop[0]))
			light._process(0.1)
			light._process(MarketLight.ADAPT_SEC)
			_check_light_there(scene, stop[1], "%.2f m from the middle of the cold room, preset %d" % [stop[0], preset])
		_check.call(crossed, [true, false], "One change on the way in and one on the way out")
	camera.global_position = room.to_global(Vector3(0.0, 6.0, 0.0))
	light._process(0.1)
	_check_light_there(scene, false, "On the roof of the cold room")
	if before != null:
		before.make_current()


func _check_light_there(scene: Node3D, is_cold: bool, where: String) -> void:
	var environment: Environment = _environment(scene)
	var like: Environment = COLD if is_cold else MARKET
	_check.call([(scene.get_node(^"Sun") as Node3D).visible, environment.background_mode,
			environment.tonemap_exposure, is_equal_approx(environment.ambient_light_energy, like.ambient_light_energy)],
			[not is_cold, like.background_mode, 1.0, true], where)


## The way there only changes what is in MARKET_CHANGES, so nothing else may differ, with the
## lights on or out.
func _test_market_changes() -> void:
	var differs: Array = MARKET.get_property_list().map(func(property: Dictionary) -> StringName:
		return StringName(property["name"])).filter(func(property: StringName) -> bool:
			return not property in [&"resource_path", &"resource_scene_unique_id", &"sky", &"adjustment_enabled"] \
					and [MARKET, BLACKOUT].any(func(there: Environment) -> bool:
						return there.get(property) != WARM.get(property)))
	var expected: Array = Look.MARKET_CHANGES.duplicate()
	differs.sort()
	expected.sort()
	_check.call(differs, expected, "All that tells the supermarket's air from the home island's")


func _check_costs(world: Node3D, where: String, enabled: bool) -> void:
	var environment: Environment = _environment(world)
	_check.call(environment.ssao_enabled, enabled, "SSAO of %s" % where)
	_check.call(environment.volumetric_fog_enabled, enabled, "Volumetric fog of %s" % where)
	_check.call(environment.glow_enabled, enabled, "Glow of %s" % where)


func _environment(world: Node3D) -> Environment:
	return (world.get_node(^"WorldEnvironment") as WorldEnvironment).environment

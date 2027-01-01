extends SceneTree # seconds: 9 # green: ^WORLD WIRE SUMMARY: [1-9][0-9]* passed, 0 failed
## Validates BFS 10/10 island assembly, safe Haven.reach expansion, module contracts,
## GalleryPortal wiring, and AssetGallery M3 preview/return behavior.
## Run: godot --headless --path . --script res://tests/world_wire_check.gd

const GALLERY_SCENE: PackedScene = preload("res://scenes/world/asset_gallery.tscn")
const PORTAL_SCENE: PackedScene = preload("res://scenes/world/gallery_portal.tscn")
const MODULE_01_SCENE: PackedScene = preload("res://scenes/world/modules/module_01_parking_lot.tscn")
const ROUTE_DATA: RouteData = preload("res://data/routes/parking_lot.tres")

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	_test_connector_table_matches_scenes()
	_test_bfs_layouts_and_determinism()
	_test_canonical_fallback()
	_test_reach_expansion_preserves_south_and_min_y()
	_test_route_builds_modules_without_moving_power_door()
	await _test_island_module_tests()
	_test_gallery_portal_scene()
	_test_local_training_flag_helper()
	await _test_asset_gallery()
	print("WORLD WIRE SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_connector_table_matches_scenes() -> void:
	for mod_id: StringName in IslandLayout.MODULE_SCENES:
		var path: String = IslandLayout.MODULE_SCENES[mod_id]
		var inst: Node3D = (load(path) as PackedScene).instantiate() as Node3D
		var found: Array[StringName] = []
		for child: Node in inst.find_children("*", "Marker3D", true, false):
			if child.is_in_group(&"module_connectors"):
				var short: String = String(child.name).trim_prefix("Connector_")
				found.append(StringName(short.substr(0, 1)))
		var expected: Array = IslandLayout.doors_of(mod_id)
		var match_ok: bool = found.size() == expected.size()
		for dir: Variant in expected:
			if not found.has(dir):
				match_ok = false
		_check(match_ok, "%s connectors match scene markers (%s)" % [mod_id, found])
		inst.free()


func _test_bfs_layouts_and_determinism() -> void:
	var seen_layouts: Dictionary[String, bool] = {}
	for seed_val: int in [0, 1, 7, 42, 1337, 99999]:
		var res_a: Dictionary = IslandLayout.compute_layout(seed_val)
		var res_b: Dictionary = IslandLayout.compute_layout(seed_val)
		var lay_a: Dictionary[StringName, Vector2i] = res_a["layout"] as Dictionary[StringName, Vector2i]
		var lay_b: Dictionary[StringName, Vector2i] = res_b["layout"] as Dictionary[StringName, Vector2i]
		_check(lay_a == lay_b and res_a["used_seed"] == res_b["used_seed"],
				"seed %d is deterministic" % seed_val)
		_check(int(res_a["reachable"]) == IslandLayout.TOTAL_MODULES,
				"seed %d reaches 10/10 modules via BFS (%s)" % [seed_val, res_a["reachable"]])
		_check(not IslandLayout.has_overlap(lay_a),
				"seed %d has zero cell overlap" % seed_val)
		var all_north: bool = true
		for mod_id: StringName in lay_a:
			if lay_a[mod_id].y < 0:
				all_north = false
		_check(all_north, "seed %d keeps all modules at gy >= 0" % seed_val)
		seen_layouts[str(lay_a)] = true
	_check(seen_layouts.size() >= 2, "multiple seeds produce distinct layouts (%d)" % seen_layouts.size())


func _test_canonical_fallback() -> void:
	var canonical: Dictionary[StringName, Vector2i] = IslandLayout.CANONICAL_LAYOUT.duplicate()
	_check(canonical.size() == 9, "canonical fallback places 9 interior modules")
	_check(IslandLayout.bfs_reachable_count(canonical) == 10,
			"canonical fallback reaches 10/10 modules via BFS")
	_check(not IslandLayout.has_overlap(canonical), "canonical fallback has zero overlap")


func _test_reach_expansion_preserves_south_and_min_y() -> void:
	var base: AABB = AABB(Vector3(-30.0, -16.0, -36.0), Vector3(60.0, 500.0, 66.0))
	var res: Dictionary = IslandLayout.compute_layout(42)
	var placed: Dictionary[StringName, Vector2i] = res["layout"] as Dictionary[StringName, Vector2i]
	var expanded: AABB = IslandLayout.expand_reach_safely(base, placed)
	_check(is_equal_approx(expanded.end.z, base.end.z),
			"expanded reach preserves +Z south edge (%.1f == %.1f)" % [expanded.end.z, base.end.z])
	_check(is_equal_approx(expanded.position.y, base.position.y),
			"expanded reach preserves min_y (%.1f == %.1f)" % [expanded.position.y, base.position.y])
	_check(expanded.position.z < base.position.z,
			"expanded reach extends north (-Z) to %.1f" % expanded.position.z)
	for mod_id: StringName in placed:
		var pt: Vector3 = IslandLayout.grid_to_local(placed[mod_id]) + Vector3(0.0, 1.0, 0.0)
		_check(expanded.has_point(pt), "expanded reach contains %s center" % mod_id)


func _test_route_builds_modules_without_moving_power_door() -> void:
	var route: Route = Route.new()
	route.data = ROUTE_DATA
	var island: Haven = MODULE_01_SCENE.instantiate() as Haven
	island.name = &"Island"
	route.add_child(island)
	root.add_child(route)
	var door: Node3D = island.get_node(^"PowerDoor") as Node3D
	_check(door != null and door.position.is_equal_approx(Vector3(0.0, 0.0, -24.8)),
			"PowerDoor untouched at (0, 0, -24.8)")
	_check(route.island_builder != null and route.island_builder.built_modules.size() == 9,
			"Route built 9 interior modules via IslandBuilder")
	_check(route.island_builder.bfs_reachable == 10,
			"Route IslandBuilder BFS reachable == 10")
	var bad_layers: Array[String] = []
	var shadow_lights: int = 0
	for child: Node in route.island_builder.find_children("*", "StaticBody3D", true, false):
		var body: StaticBody3D = child as StaticBody3D
		# What is see-through is IslandModuleTests' to judge.
		if (body.collision_layer & 513) != 513 and body.name != &"Ice":
			bad_layers.append(String(route.island_builder.get_path_to(body)))
	for child: Node in route.island_builder.find_children("*", "Light3D", true, false):
		if (child as Light3D).shadow_enabled:
			shadow_lights += 1
	_check(bad_layers.is_empty(), "all generated StaticBody3D use layer 513 (%s)" % [bad_layers])
	_check(shadow_lights == 0, "IslandBuilder creates zero shadow lights")
	var rail_north: MeshInstance3D = route.island_builder.get_node(^"Walkway/RailNorth") as MeshInstance3D
	var rail_min_x: float = rail_north.position.x - ((rail_north.mesh as BoxMesh).size.x * 0.5)
	var apron: MeshInstance3D = route.island_builder.get_node(^"Walkway/EntryApron") as MeshInstance3D
	var apron_min_x: float = apron.position.x - ((apron.mesh as BoxMesh).size.x * 0.5)
	_check(rail_min_x >= 2.0, "RailNorth clears module_02 south doorway (min_x=%.2f)" % rail_min_x)
	_check(apron_min_x <= -2.5, "EntryApron covers west jamb clearance (min_x=%.2f)" % apron_min_x)
	_check(route.get_node_or_null(^"GalleryPortal") == null,
			"GalleryPortal absent outside local_training")
	route.free()


func _test_island_module_tests() -> void:
	var suite: IslandModuleTests = IslandModuleTests.new()
	await suite.run(self, func(actual: Variant, expected: Variant, label: String) -> void:
		_check(actual == expected, "IslandModuleTests: %s" % label))


func _test_gallery_portal_scene() -> void:
	var portal: GalleryPortal = PORTAL_SCENE.instantiate() as GalleryPortal
	root.add_child(portal)
	var reach: Interactable = portal.get_node_or_null(^"Reach") as Interactable
	_check(reach != null and reach.is_in_group(&"interactable"),
			"GalleryPortal Reach is in interactable group")
	_check(reach != null and reach.words.contains("Galeria"),
			"GalleryPortal prompt mentions Galeria")
	var post: StaticBody3D = portal.get_node_or_null(^"Post") as StaticBody3D
	_check(post != null and post.collision_layer == 513,
			"GalleryPortal Post collision_layer == 513")
	# M4.6a, docs/contracts/02-input-map.md: the written control is that of the device in use.
	var board: SignBoard = portal.get_node(^"Post/Board") as SignBoard
	var button: InputEventJoypadButton = InputEventJoypadButton.new()
	button.pressed = true
	InputGlyphs.live.observe(button)
	_check(board.body.begins_with("[X] "), "GalleryPortal board names the button of the gamepad")
	var key: InputEventKey = InputEventKey.new()
	key.pressed = true
	InputGlyphs.live.observe(key)
	_check(board.body.begins_with("[E] "), "GalleryPortal board names the key of the keyboard")
	portal.free()


func _test_local_training_flag_helper() -> void:
	_check(not IslandLayout.is_local_training(null), "is_local_training(null) is false")
	var plain: Node = Node.new()
	_check(not IslandLayout.is_local_training(plain), "is_local_training(without prop) is false")
	plain.free()
	var script: GDScript = GDScript.new()
	script.source_code = "extends Node\nvar local_training: bool = true\n"
	script.reload()
	var fake: Node = script.new() as Node
	_check(IslandLayout.is_local_training(fake), "is_local_training(true) is true")
	fake.set(&"local_training", false)
	_check(not IslandLayout.is_local_training(fake), "is_local_training(false) is false")
	fake.free()
	fake = null
	script = null


func _test_asset_gallery() -> void:
	var gallery: AssetGallery = GALLERY_SCENE.instantiate() as AssetGallery
	root.add_child(gallery)
	await process_frame
	var m3: Array[StringName] = gallery.get_m3_models_found()
	_check(m3.size() == 10, "AssetGallery contains all 10 M3 preview models (%d/10)" % m3.size())
	_check(gallery.get_node_or_null(^"InviteExit") != null, "AssetGallery has InviteExit")
	var cam: Camera3D = gallery.get_node(^"Camera3D") as Camera3D
	var before: Transform3D = cam.transform
	gallery.focus_m3_preview()
	_check(not cam.transform.is_equal_approx(before), "focus_m3_preview moves camera")
	gallery.reset_overview()
	_check(cam.transform.is_equal_approx(before), "reset_overview restores camera")
	_check(gallery.get_return_scene_path() == AssetGallery.MENU_PATH,
			"AssetGallery returns to main_menu outside local_training")
	var net: Node = root.get_node_or_null(^"NetworkManager")
	if net != null and "local_training" in net:
		net.set(&"local_training", true)
		_check(gallery.get_return_scene_path() == AssetGallery.ONLINE_PATH,
				"AssetGallery returns to online_world in local_training")
		net.set(&"local_training", false)
	gallery.queue_free()
	await process_frame
	await process_frame


func _check(ok: bool, label: String) -> void:
	if ok:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failed += 1
		push_error("FAIL: %s" % label)

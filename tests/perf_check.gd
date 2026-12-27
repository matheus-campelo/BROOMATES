extends SceneTree # order: 11 # green: ^PERF SUMMARY static_budget_failures=0$
## Medicao de performance headless (Nota 10, Onda 1). Uso:
## godot --headless --path . -s res://tests/perf_check.gd
## Driver dummy: NAO mede GPU/VRAM/draw calls reais. Mede censo estatico (proxy de draw calls), CPU de frame, custo A/B dos SkeletonModifier3D e hitch de variante. Orcamentos CONTRACTS 10-11; exit 1 so em quebra estatica. Sem tipos de gameplay: mago = grupo "players", variante via call().

const GAME_WORLD_SCENE: PackedScene = preload("res://scenes/main/game_world.tscn")
const WIZARD_SCENE: PackedScene = preload("res://scenes/player/wizard_player.tscn")
const BUDGET_CHAR_TRIS: int = 20000
const BUDGET_DRAW_CALLS: int = 700
const BUDGET_SHADOW_LIGHTS: int = 2
const BUDGET_NON_WIZARD_TRIS: int = 60000
const BUDGET_MAX_NON_WIZARD_MESH_TRIS: int = 5000
const BUDGET_PARTICLE_AMOUNT: int = 512
const BUDGET_FRAME_MS: float = 16.6
const MEASURE_FRAMES: int = 240
const WARMUP_FRAMES: int = 30  # frames de aquecimento por condicao

var _static_failures: int = 0
var _mesh_tris_cache: Dictionary = {}
func _initialize() -> void:
	call_deferred(&"_run")
func _run() -> void:
	print("PERF == BROOMMATES perf_check (headless, sem GPU) ==")
	print("PERF cpu=", OS.get_processor_name(), " cores=", OS.get_processor_count())
	print("PERF video_adapter='", RenderingServer.get_video_adapter_name(), "' (vazio em headless: GPU/VRAM = N/D)")
	_print_rendering_settings()
	var t0: int = Time.get_ticks_usec()
	var world: Node3D = GAME_WORLD_SCENE.instantiate() as Node3D
	var t_instantiate: float = _ms_since(t0)
	root.add_child(world)
	Engine.max_fps = 60  # paceia p/ monitores de CPU serem comparaveis
	await _settle(10)
	print("PERF instantiate game_world ms=", snappedf(t_instantiate, 0.01), " (preload; sem upload de GPU)")
	var census1: Dictionary = _census(world)
	_print_census("game_world (%d magos)" % int(census1["players"]), census1)
	var glb_present: bool = FileAccess.file_exists("res://assets/models/char_wizard.glb")
	if glb_present and int(census1["wizard_tris"]) == 0:
		_verdict("modelo do mago carregado (GLB presente)", false,
			"0 tris: cena quebrada ou visual nao montou; medicao invalida")
	else:
		var per_wizard: int = int(census1["wizard_tris"]) / maxi(1, int(census1["players"]))
		_verdict("tris por mago <= %d" % BUDGET_CHAR_TRIS, per_wizard <= BUDGET_CHAR_TRIS,
			"%d tris/mago (%d magos)" % [per_wizard, int(census1["players"])])
	var non_wizard_tris: int = int(census1["tris_visible"]) - int(census1["wizard_tris"])
	for v: Array in [["superficies vista (proxy draw) <= %d" % BUDGET_DRAW_CALLS, int(census1["surfaces_visible"]) <= BUDGET_DRAW_CALLS, "%d" % int(census1["surfaces_visible"])], ["luzes c/ sombra <= %d/modulo" % BUDGET_SHADOW_LIGHTS, int(census1["shadow_lights"]) <= BUDGET_SHADOW_LIGHTS, "%d na cena" % int(census1["shadow_lights"])], ["tris nao-mago <= %d" % BUDGET_NON_WIZARD_TRIS, non_wizard_tris <= BUDGET_NON_WIZARD_TRIS, "%d" % non_wizard_tris], ["maior mesh nao-mago <= %d tris" % BUDGET_MAX_NON_WIZARD_MESH_TRIS, int(census1["max_non_wizard_mesh_tris"]) <= BUDGET_MAX_NON_WIZARD_MESH_TRIS, "%d (%s)" % [int(census1["max_non_wizard_mesh_tris"]), String(census1["max_non_wizard_mesh_name"])]], ["soma amount particulas <= %d" % BUDGET_PARTICLE_AMOUNT, int(census1["particle_amount"]) <= BUDGET_PARTICLE_AMOUNT, "%d em %d emissores" % [int(census1["particle_amount"]), int(census1["particles"])]]]:
		_verdict(String(v[0]), bool(v[1]), String(v[2]))
	await _measure_variant_hitch(world)
	_print_frame_stats("game_world idle", await _frame_stats())
	await _measure_modifiers(world)
	await _measure_four_wizards(world)
	print("PERF N/D headless: fps GPU, VRAM (orcamento 1.5 GB), draw calls ", "reais, upload da variante; GTX 1060 exige maquina real (CONTRACTS 11).")
	print("PERF SUMMARY static_budget_failures=", _static_failures)
	quit(1 if _static_failures > 0 else 0)
func _print_rendering_settings() -> void:
	var keys: Array[String] = ["rendering/anti_aliasing/quality/msaa_3d", "rendering/anti_aliasing/quality/screen_space_aa", "rendering/lights_and_shadows/directional_shadow/size", "rendering/lights_and_shadows/positional_shadow/atlas_size", "rendering/environment/ssao/quality", "rendering/environment/volumetric_fog/volume_size", "rendering/reflections/sky_reflections/roughness_layers", "rendering/textures/default_filters/anisotropic_filtering_level", "rendering/textures/vram_compression/import_s3tc_bptc"]
	for key: String in keys:
		print("PERF setting ", key, "=", ProjectSettings.get_setting(key))
	var msaa: int = int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d", 0))
	var ssaa: int = int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/screen_space_aa", 0))
	_verdict("settings AA: msaa_3d=0 (off) + screen_space_aa=2 (SMAA)", msaa == 0 and ssaa == 2, "msaa_3d=%d screen_space_aa=%d" % [msaa, ssaa])
func _census(root_node: Node) -> Dictionary:
	var c: Dictionary = {"nodes": 0, "mesh_instances": 0, "surfaces_visible": 0, "surfaces_shadow_casters": 0, "tris_visible": 0, "wizard_tris": 0, "skinned_surfaces": 0, "shadow_lights": 0, "physics_bodies": 0, "skeleton_bones": 0, "modifiers": 0, "particles": 0, "particle_amount": 0, "max_non_wizard_mesh_tris": 0, "max_non_wizard_mesh_name": "", "players": 0}
	var materials: Dictionary = {}
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		c["nodes"] = int(c["nodes"]) + 1
		if node.is_in_group(&"players"):
			c["players"] = int(c["players"]) + 1
		for child: Node in node.get_children():
			stack.append(child)
		if node is MeshInstance3D:
			_census_mesh(node as MeshInstance3D, c, materials)
		elif node is Light3D and (node as Light3D).shadow_enabled:
			c["shadow_lights"] = int(c["shadow_lights"]) + 1
		elif node is PhysicsBody3D:
			c["physics_bodies"] = int(c["physics_bodies"]) + 1
		elif node is Skeleton3D:
			c["skeleton_bones"] = int(c["skeleton_bones"]) + (node as Skeleton3D).get_bone_count()
		elif node is SkeletonModifier3D:
			c["modifiers"] = int(c["modifiers"]) + 1
		elif node is GPUParticles3D or node is CPUParticles3D:
			c["particles"] = int(c["particles"]) + 1
			c["particle_amount"] = int(c["particle_amount"]) + int(node.get(&"amount"))
	c["unique_materials"] = materials.size()
	return c
func _census_mesh(mi: MeshInstance3D, c: Dictionary, materials: Dictionary) -> void:
	if mi.mesh == null:
		return
	c["mesh_instances"] = int(c["mesh_instances"]) + 1
	var in_wizard: bool = _is_in_wizard(mi)
	var mesh_tris: int = 0
	# A mesh that only casts repeats, for the sun, pieces already counted here.
	var seen: bool = mi.is_visible_in_tree() and mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for s: int in mi.mesh.get_surface_count():
		if seen:
			c["surfaces_visible"] = int(c["surfaces_visible"]) + 1
			var surf_tris: int = _surface_tris(mi.mesh, s)
			mesh_tris += surf_tris
			c["tris_visible"] = int(c["tris_visible"]) + surf_tris
			if in_wizard:
				c["wizard_tris"] = int(c["wizard_tris"]) + surf_tris
			if mi.skin != null:
				c["skinned_surfaces"] = int(c["skinned_surfaces"]) + 1
		if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			c["surfaces_shadow_casters"] = int(c["surfaces_shadow_casters"]) + 1
		var mat: Material = mi.get_surface_override_material(s)
		if mat == null:
			mat = mi.mesh.surface_get_material(s)
		if mat != null:
			materials[mat.get_instance_id()] = true
	if not in_wizard and mesh_tris > int(c["max_non_wizard_mesh_tris"]):
		c["max_non_wizard_mesh_tris"] = mesh_tris
		c["max_non_wizard_mesh_name"] = String(mi.get_parent().name) + "/" + String(mi.name)
func _is_in_wizard(node: Node) -> bool:
	var n: Node = node
	while n != null:
		if n.is_in_group(&"players"):
			return true
		n = n.get_parent()
	return false
func _surface_tris(mesh: Mesh, surface: int) -> int:
	var key: String = str(mesh.get_instance_id()) + ":" + str(surface)
	if _mesh_tris_cache.has(key):
		return int(_mesh_tris_cache[key])
	var tris: int = 0
	var arrays: Array = mesh.surface_get_arrays(surface)
	if arrays.size() == Mesh.ARRAY_MAX:
		var index: Variant = arrays[Mesh.ARRAY_INDEX]
		var vertex: Variant = arrays[Mesh.ARRAY_VERTEX]
		if index is PackedInt32Array and (index as PackedInt32Array).size() > 0:
			tris = (index as PackedInt32Array).size() / 3
		elif vertex is PackedVector3Array:
			tris = (vertex as PackedVector3Array).size() / 3
	_mesh_tris_cache[key] = tris
	return tris
func _print_census(label: String, c: Dictionary) -> void:
	print("PERF census[", label, "] nodes=", c["nodes"], " mesh_instances=", c["mesh_instances"], " surfaces_visible=", c["surfaces_visible"], " shadow_caster_surfaces=", c["surfaces_shadow_casters"], " tris_visible=", c["tris_visible"], " wizard_tris=", c["wizard_tris"], " skinned_surfaces=", c["skinned_surfaces"], " unique_materials=", c["unique_materials"], " shadow_lights=", c["shadow_lights"], " physics_bodies=", c["physics_bodies"], " skeleton_bones=", c["skeleton_bones"], " modifiers=", c["modifiers"], " particles=", c["particles"], " particle_amount=", c["particle_amount"], " max_non_wizard_mesh=", c["max_non_wizard_mesh_name"], ":", c["max_non_wizard_mesh_tris"])
	print("PERF draw_proxy[", label, "] main_pass~", c["surfaces_visible"], " + sombra PSSM ate 4x", c["surfaces_shadow_casters"], " + depth prepass ~", c["surfaces_visible"], " (proxy estatico; culling real so com GPU)")
func _measure_variant_hitch(world: Node3D) -> void:
	var wizard: Node = world.get_node_or_null("WizardPlayer")
	if wizard == null or not wizard.has_method(&"set_color_variant"):
		print("PERF variant_hitch N/D: WizardPlayer/set_color_variant ausente")
		return
	for variant: int in [1, 2, 3, 1, 0]:
		var t0: int = Time.get_ticks_usec()
		wizard.call(&"set_color_variant", variant)
		print("PERF variant_hitch set_color_variant(", variant, ") ms=",
			snappedf(_ms_since(t0), 0.01),
			" (ShaderMaterial; 1a exibicao compila shader na GPU = N/D headless)")
	await _settle(5)
func _measure_modifiers(world: Node3D) -> void:
	var mods: Array[SkeletonModifier3D] = []
	_collect_modifiers(world, mods)
	var anims: Array[AnimationPlayer] = []
	_collect_anim_players(world, anims)
	if mods.is_empty() or anims.is_empty():
		print("PERF modifiers N/D: mods=", mods.size(), " anim_players=", anims.size())
		return
	# Micro-benchmark: advance() sincrono = animacao + modifiers, sem fisica/render/throttling; 2 ciclos p/ expor o ruido.
	var types: Array[String] = []
	for mod: SkeletonModifier3D in mods:
		if not types.has(_mod_label(mod)):
			types.append(_mod_label(mod))
	for cycle: int in 2:
		var base: float = _advance_ms(anims, mods, "")
		print("PERF advance[ciclo ", cycle, "] todos on ms/frame=", snappedf(base, 0.001),
			" (", mods.size(), " modifiers, ", anims.size(), " magos)")
		for type_name: String in types:
			var off: float = _advance_ms(anims, mods, type_name)
			print("PERF modifier_cost ", type_name, " ms/frame~", snappedf(base - off, 0.001))
		var all_off: float = _advance_ms(anims, mods, "*")
		print("PERF modifier_cost TOTAL ms/frame~", snappedf(base - all_off, 0.001),
			" (animacao sem modifiers=", snappedf(all_off, 0.001), ")")
	for mod: SkeletonModifier3D in mods:
		mod.active = false
	_print_frame_stats("modifiers TODOS off (frame)", await _frame_stats())
	for mod: SkeletonModifier3D in mods:
		mod.active = true
func _advance_ms(anims: Array[AnimationPlayer], mods: Array[SkeletonModifier3D],
		off_type: String) -> float:
	for mod: SkeletonModifier3D in mods:
		mod.active = off_type != "*" and _mod_label(mod) != off_type
	var iterations: int = 3000
	var t0: int = Time.get_ticks_usec()
	for i: int in iterations:
		for ap: AnimationPlayer in anims:
			ap.advance(1.0 / 60.0)
	return float(Time.get_ticks_usec() - t0) / 1000.0 / float(iterations)
func _measure_four_wizards(world: Node3D) -> void:
	for i: int in 3:  # +3 sobre os ja em cena (split local)
		var extra: Node3D = WIZARD_SCENE.instantiate() as Node3D
		extra.position = Vector3(2.0 + 2.0 * float(i), 0.05, 3.0)
		world.add_child(extra)
		if extra.has_method(&"set_color_variant"):
			extra.call(&"set_color_variant", i + 1)
	await _settle(10)
	var census4: Dictionary = _census(world)
	_print_census("game_world +3 magos (%d total)" % int(census4["players"]), census4)
	_verdict("superficies vista +%d magos <= %d" % [int(census4["players"]), BUDGET_DRAW_CALLS],
		int(census4["surfaces_visible"]) <= BUDGET_DRAW_CALLS, "%d" % int(census4["surfaces_visible"]))
	_print_frame_stats("game_world +3 magos idle", await _frame_stats())
func _frame_stats() -> Dictionary:
	await _settle(WARMUP_FRAMES)
	var wall: Array[float] = []
	var cpu0: float = _cpu_time_ms()
	var prev: int = Time.get_ticks_usec()
	for i: int in MEASURE_FRAMES:
		await process_frame
		var now: int = Time.get_ticks_usec()
		wall.append(float(now - prev) / 1000.0)
		prev = now
	wall.sort()
	# CPU do processo (utime+stime): imune a throttling de quota da VM, que contamina wall/TIME_* (p95 ~82 ms nesta VM).
	var cpu_ms: float = (_cpu_time_ms() - cpu0) / float(MEASURE_FRAMES)
	return {"wall_median_ms": wall[MEASURE_FRAMES / 2], "wall_p95_ms": wall[int(float(MEASURE_FRAMES) * 0.95)], "wall_max_ms": wall[MEASURE_FRAMES - 1], "cpu_ms": cpu_ms}
func _cpu_time_ms() -> float:
	var f: FileAccess = FileAccess.open("/proc/self/stat", FileAccess.READ)
	if f == null:
		return -1.0
	var line: String = f.get_line()  # /proc reporta tamanho 0: get_line, nao get_as_text
	var tail: PackedStringArray = line.split(") ")
	if tail.size() < 2:
		return -1.0
	var parts: PackedStringArray = tail[1].split(" ")
	return (float(parts[11]) + float(parts[12])) * 10.0  # ticks 100 Hz -> ms
func _print_frame_stats(label: String, s: Dictionary) -> void:
	print("PERF frame[", label, "] wall_median_ms=", snappedf(float(s["wall_median_ms"]), 0.001), " wall_p95_ms=", snappedf(float(s["wall_p95_ms"]), 0.001), " wall_max_ms=", snappedf(float(s["wall_max_ms"]), 0.001), " cpu_ms/frame=", snappedf(float(s["cpu_ms"]), 0.001), " (orcamento frame total ", BUDGET_FRAME_MS, " ms c/ GPU)")
func _mod_label(mod: SkeletonModifier3D) -> String:
	var script: Script = mod.get_script() as Script
	return script.resource_path.get_file() if script != null else String(mod.name)
func _collect_modifiers(node: Node, out: Array[SkeletonModifier3D]) -> void:
	if node is SkeletonModifier3D:
		out.append(node as SkeletonModifier3D)
	for child: Node in node.get_children():
		_collect_modifiers(child, out)
func _collect_anim_players(node: Node, out: Array[AnimationPlayer]) -> void:
	if node is AnimationPlayer:
		out.append(node as AnimationPlayer)
	for child: Node in node.get_children():
		_collect_anim_players(child, out)
func _settle(frames: int) -> void:
	for i: int in frames:
		await process_frame
func _ms_since(t0: int) -> float:
	return float(Time.get_ticks_usec() - t0) / 1000.0
func _verdict(label: String, ok: bool, detail: String) -> void:
	if not ok:
		_static_failures += 1
	print("PERF verdict ", "PASS" if ok else "FAIL", " ", label, " (", detail, ")")

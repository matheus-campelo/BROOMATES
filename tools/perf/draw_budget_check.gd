extends SceneTree
## Draw call gate (CONTRACTS 10): counts RENDER_TOTAL_DRAW_CALLS_IN_FRAME in the real online world,
## the frame the game draws (shadows and HUD included), and fails above 700 in any view.
## Needs a real renderer, so it runs in a window on a virtual screen with software Vulkan, not
## --headless, where the count is 0. Usage, in that window:
##   godot --path . --resolution 1920x1080 --rendering-driver vulkan --rendering-method forward_plus \
##     -s res://tools/perf/draw_budget_check.gd [-- --push-over-budget]
## --push-over-budget counts only one view, with boxes past the limit, and must exit 1: it proves
## the gate can fail.

const WORLD: PackedScene = preload("res://scenes/main/online_world.tscn")
const BUDGET_DRAW_CALLS: int = 700
const PUSH_BOXES: int = 300
const PUSHED_VIEW: StringName = &"home_pad_pushed"
const PUSH_ARG: String = "--push-over-budget"
const SETTLE_FRAMES: int = 9
const SAMPLE_FRAMES: int = 2
const EYE: Vector3 = Vector3(0, 2.6, 12)
## Yaw in quarter turns, as the home pad was walked around: the four corners plus between.
const YAW_STEPS: Array[float] = [0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 7.5, 7.75]
const ORBIT_STEPS: int = 8

var _stage: DrawBudgetStage
var _camera: Camera3D
var _world: Node3D
var _peaks: Dictionary[StringName, int] = {}
var _failures: Array[String] = []
var _stand: Vector3 = Vector3.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var net: NetworkManagerNode = root.get_node(^"NetworkManager")
	net.start_local_training()
	net.local_training = false
	net.world_seed = DrawBudgetStage.SEED
	_world = WORLD.instantiate()
	root.add_child(_world)
	current_scene = _world
	var game: GameManagerNode = root.get_node(^"GameManager")
	game.start_night(2, 1)
	_stage = DrawBudgetStage.new(_world)
	_stage.load_night(game)
	_camera = Camera3D.new()
	_camera.fov = root.get_camera_3d().fov
	_world.add_child(_camera)
	_camera.current = true
	if OS.get_cmdline_user_args().has(PUSH_ARG):
		await _push_over_budget()
	else:
		await _sweep_all()
	_verdict()
	_world.queue_free()
	await _frames(2)
	net.leave_room()
	quit(1 if not _failures.is_empty() else 0)


func _sweep_all() -> void:
	for layout: DrawBudgetStage.HomeLayout in DrawBudgetStage.home_layouts():
		await _stage_and_settle(func() -> void: _stage.place_home(layout))
		await _sweep_home(layout)
		if layout.name == DrawBudgetStage.PAD_VIEW:
			_stage.undress()
			await _sweep_home(layout, "bare")
	await _sweep_island()


## Places the group with the world running, lets physics settle, then freezes it for the sweep.
func _stage_and_settle(place: Callable) -> void:
	_world.process_mode = Node.PROCESS_MODE_INHERIT
	place.call()
	await _frames(SETTLE_FRAMES)
	_world.process_mode = Node.PROCESS_MODE_DISABLED


func _sweep_home(layout: DrawBudgetStage.HomeLayout, state: String = "dressed") -> void:
	_camera.position = EYE
	_camera.rotation = Vector3(deg_to_rad(layout.pitch), 0.0, 0.0)
	for step: float in YAW_STEPS:
		_camera.rotation.y = step * PI / 4.0
		await _sample(StringName(layout.name), "%s yaw=%s" % [state, step])


## Two looks at the island: from above, the whole of it; and from the group standing on it.
func _sweep_island() -> void:
	var centre: Vector3 = _stage.island_centre()
	var radius: float = _stage.island_radius(centre)
	for step: int in ORBIT_STEPS:
		var angle: float = TAU * float(step) / float(ORBIT_STEPS)
		_camera.position = centre + Vector3(sin(angle), 0.0, cos(angle)) * radius \
			+ Vector3.UP * radius * DrawBudgetStage.ORBIT_HEIGHT_FACTOR
		_camera.look_at(centre)
		await _sample(DrawBudgetStage.ISLAND_VIEW, "above=%d" % step)
	await _stage_and_settle(func() -> void: _stand = _stage.place_island_group())
	var stand: Vector3 = _stand
	for step: int in ORBIT_STEPS:
		var angle: float = TAU * float(step) / float(ORBIT_STEPS)
		_camera.position = stand + Vector3(sin(angle), 0.0, cos(angle)) * DrawBudgetStage.GROUND_EYE_M \
			+ Vector3.UP * DrawBudgetStage.GROUND_HEIGHT_M
		_camera.look_at(stand + Vector3.UP * DrawBudgetStage.GROUND_HEIGHT_M)
		await _sample(DrawBudgetStage.ISLAND_VIEW, "ground=%d" % step)


## Boxes in front of the home camera: each is one more draw call the gate must see as over.
func _push_over_budget() -> void:
	await _stage_and_settle(func() -> void: _stage.place_home(DrawBudgetStage.home_layouts()[0]))
	_camera.position = EYE
	_camera.rotation = Vector3(deg_to_rad(-15.0), 0.0, 0.0)
	for index: int in PUSH_BOXES:
		var box: MeshInstance3D = MeshInstance3D.new()
		box.mesh = BoxMesh.new()
		box.position = Vector3(-6.0 + 12.0 * float(index % 20) / 19.0, 0.5 + float(index / 20) * 0.3, 6.0)
		_world.add_child(box)
	await _sample(PUSHED_VIEW, "boxes=%d" % PUSH_BOXES)


func _sample(view: StringName, label: String) -> void:
	await _frames(SAMPLE_FRAMES)
	var total: int = _calls()
	print("DRAW view=%s %s total=%d visible/shadow/canvas=%s" % [view, label, total, _breakdown()])
	_peaks[view] = maxi(int(_peaks.get(view, 0)), total)


func _verdict() -> void:
	var worst: int = 0
	for view: StringName in _peaks:
		var peak: int = _peaks[view]
		print("DRAW PEAK view=%s total=%d budget=%d" % [view, peak, BUDGET_DRAW_CALLS])
		worst = maxi(worst, peak)
		if peak > BUDGET_DRAW_CALLS:
			_failures.append("%s=%d" % [view, peak])
	print("DRAW SUMMARY peak=%d budget=%d views=%d" % [worst, BUDGET_DRAW_CALLS, _peaks.size()])
	if _failures.is_empty():
		print("DRAW PASS")
	else:
		print("DRAW FAIL over %d: %s" % [BUDGET_DRAW_CALLS, ", ".join(_failures)])


func _calls() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _breakdown() -> Array[int]:
	var result: Array[int] = []
	for pass_type: Viewport.RenderInfoType in [Viewport.RENDER_INFO_TYPE_VISIBLE,
			Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_TYPE_CANVAS]:
		result.append(root.get_render_info(pass_type, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	return result


func _frames(count: int) -> void:
	for i: int in count:
		await RenderingServer.frame_post_draw

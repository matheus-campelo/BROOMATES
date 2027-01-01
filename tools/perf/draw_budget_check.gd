extends SceneTree
## Draw call gate (CONTRACTS 10): counts RENDER_TOTAL_DRAW_CALLS_IN_FRAME in the real online world,
## the frame the game draws (shadows and HUD included), and fails above 700 in any view.
## Needs a real renderer, so it runs in a window on a virtual screen with software Vulkan, not
## --headless, where the count is 0. Usage, in that window:
##   godot --path . --resolution 1920x1080 --rendering-driver vulkan --rendering-method forward_plus \
##     -s res://tools/perf/draw_budget_check.gd
## Each run ends with a proof that the gate can fail: it pushes one view past the limit with
## boxes, and fails if that view is not found over it.
## With `-- --profile` it also prints, for each sample, the frame time, the video memory and the
## pipelines compiled, and how long the night took to load, with the world running and vsync off. Meaningful only on a real card.

const WORLD: PackedScene = preload("res://scenes/main/online_world.tscn")
const BUDGET_DRAW_CALLS: int = 700
const PUSH_BOXES: int = 300
const PUSHED_VIEW: StringName = &"home_pad_pushed"
const SETTLE_FRAMES: int = 9
const SAMPLE_FRAMES: int = 2
const PROFILE_FRAMES: int = 300
## Pipelines built while a frame waits for them, which is what stutters.
const STALLS: Array[Performance.Monitor] = [Performance.PIPELINE_COMPILATIONS_CANVAS,
	Performance.PIPELINE_COMPILATIONS_DRAW]
## Built at load or in the background; printed for the slowest frame to tell what it waited for.
const PREPARED: Array[Performance.Monitor] = [Performance.PIPELINE_COMPILATIONS_MESH,
	Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]
const EYE: Vector3 = Vector3(0, 2.6, 12)
## Yaw in quarter turns, as the home pad was walked around: the four corners plus between.
const YAW_STEPS: Array[float] = [0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 7.5, 7.75]
const ORBIT_STEPS: int = 8

var _stage: DrawBudgetStage
var _camera: Camera3D
var _world: Node3D
var _peaks: Dictionary[StringName, int] = {}
var _stand: Vector3 = Vector3.ZERO
var _profiles: bool = OS.get_cmdline_user_args().has("--profile")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if _profiles:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
		print("PROFILE adapter=%s api=%s size=%s" % [RenderingServer.get_video_adapter_name(),
				RenderingServer.get_video_adapter_api_version(), root.size])
	var started: int = Time.get_ticks_msec()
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
	if _profiles:
		await _frames(1)
		print("PROFILE load_ms=%d" % (Time.get_ticks_msec() - started))
	for layout: DrawBudgetStage.HomeLayout in DrawBudgetStage.home_layouts():
		await _stage_and_settle(func() -> void: _stage.place_home(layout))
		await _sweep_home(layout)
		if layout.name == DrawBudgetStage.PAD_VIEW:
			_stage.undress()
			await _sweep_home(layout, "bare")
	await _sweep_island()
	var failures: Array[String] = _views_over_budget()
	await _push_over_budget()
	if _views_over_budget().is_empty():
		failures.append("the pushed view was not found over it")
	if failures.is_empty():
		print("DRAW PASS")
	else:
		print("DRAW FAIL over %d: %s" % [BUDGET_DRAW_CALLS, ", ".join(failures)])
	_world.queue_free()
	await _frames(2)
	net.leave_room()
	quit(1 if not failures.is_empty() else 0)


## Places the group with the world running, lets physics settle, then freezes it for the sweep.
func _stage_and_settle(place: Callable) -> void:
	_world.process_mode = Node.PROCESS_MODE_INHERIT
	place.call()
	await _frames(SETTLE_FRAMES)
	if not _profiles:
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
	_stage.place_home(DrawBudgetStage.home_layouts()[0])
	_camera.position = EYE
	_camera.rotation = Vector3(deg_to_rad(-15.0), 0.0, 0.0)
	for index: int in PUSH_BOXES:
		var box: MeshInstance3D = MeshInstance3D.new()
		box.mesh = BoxMesh.new()
		box.position = Vector3(-6.0 + 12.0 * float(index % 20) / 19.0, 0.5 + float(index / 20) * 0.3, 6.0)
		_world.add_child(box)
	await _sample(PUSHED_VIEW, "boxes=%d" % PUSH_BOXES)


func _sample(view: StringName, label: String) -> void:
	if _profiles:
		await _profile(view, label)
	await _frames(SAMPLE_FRAMES)
	var total: int = _calls()
	print("DRAW view=%s %s total=%d visible/shadow/canvas=%s" % [view, label, total, _breakdown()])
	_peaks[view] = maxi(int(_peaks.get(view, 0)), total)


## From the first frame that shows the view, so what is built only then counts too.
func _profile(view: StringName, label: String) -> void:
	var viewport: RID = root.get_viewport_rid()
	var before: int = _stalls()
	var prepared: int = _count(PREPARED)
	var worst: String = ""
	var slowest: float = 0.0
	var frames: Array[float] = []
	var gpu: Array[float] = []
	var cpu: Array[float] = []
	var last: int = Time.get_ticks_usec()
	for i: int in PROFILE_FRAMES:
		await RenderingServer.frame_post_draw
		var now: int = Time.get_ticks_usec()
		frames.append(float(now - last) / 1000.0)
		last = now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport))
		if frames[i] > slowest:
			slowest = frames[i]
			worst = "at=%d gpu=%.2f cpu=%.2f process=%.2f stalls=%d prepared=%d" % [i, gpu[i], cpu[i],
					Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, _stalls() - before,
					_count(PREPARED) - prepared]
	var first: float = frames.max()
	frames.sort()
	gpu.sort()
	cpu.sort()
	var middle: int = PROFILE_FRAMES / 2
	var high: int = PROFILE_FRAMES * 95 / 100
	print("PROFILE view=%s %s frame_p50=%.2f p95=%.2f max=%.2f gpu_p95=%.2f cpu_p95=%.2f vram_mib=%.0f calls=%d stalls=%d worst(%s)" % [
			view, label, frames[middle], frames[high], first, gpu[high], cpu[high],
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, _calls(), _stalls() - before, worst])


func _stalls() -> int:
	return _count(STALLS)


func _count(monitors: Array[Performance.Monitor]) -> int:
	var total: int = 0
	for monitor: Performance.Monitor in monitors:
		total += int(Performance.get_monitor(monitor))
	return total


## Judges the views sampled since the last call.
func _views_over_budget() -> Array[String]:
	var over: Array[String] = []
	for view: StringName in _peaks:
		var peak: int = _peaks[view]
		print("DRAW PEAK view=%s total=%d budget=%d" % [view, peak, BUDGET_DRAW_CALLS])
		if peak > BUDGET_DRAW_CALLS:
			over.append("%s=%d" % [view, peak])
	_peaks.clear()
	return over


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

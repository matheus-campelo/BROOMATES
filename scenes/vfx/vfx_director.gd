class_name VfxDirector
extends Node3D
## Cola de integracao: escuta sinais existentes e dispara os VFX.
## Binds idempotentes P1/P2; turbo/FOV por velocidade real (polling).
const DUST_SCENE: PackedScene = preload("res://scenes/vfx/vfx_dust_puff.tscn")
const STARS_SCENE: PackedScene = preload("res://scenes/vfx/vfx_tumble_stars.tscn")
const TURBO_SCENE: PackedScene = preload("res://scenes/vfx/vfx_broom_turbo.tscn")
const RING_SCENE: PackedScene = preload("res://scenes/vfx/ring_glow.tscn")
const FRAGILE_SCENE: PackedScene = preload("res://scenes/vfx/vfx_fragile_impact.tscn")
const SPLASH_SCENE: PackedScene = preload("res://scenes/vfx/abyss_return_splash.tscn")
## A hit up to here shakes the camera in full: aboard, it is this far from the broom.
const SHAKE_NEAR_M: float = 8.0
const SHAKE_REACH_M: float = 20.0
## A crate is this much lighter than whoever feels it hit the floor.
const CRATE_WEIGHT: float = 0.2
@export var tuning: VfxTuningData
@export var poll_locomotion: bool = true
@export var run_dust_min_speed: float = 6.0  # poeira de corrida (m/s); andar e 5,2
@export var land_dust_min_fall: float = 2.5  # queda p/ poeira de pouso

# Por mago ligado: id -> {wizard, stars, dust, was_floor, fall}.
var _wizards: Dictionary = {}
var _fragile_hits: FragileHits
var _broom: Node3D = null
var _turbo: BroomTurbo = null
var _sink_speed: float = 0.0
var _juice: CameraJuice = null
var _hitstop_until_msec: int = 0
var _prev_time_scale: float = 1.0

func _ready() -> void:
	_fragile_hits = FragileHits.new(_tuning().fragile_min_speed)
	_fragile_hits.hit.connect(_on_fragile_hit)
	# Made now and never seen: else the first hit, ring or rescue of a match stops the frame.
	for scene: PackedScene in [FRAGILE_SCENE, RING_SCENE, SPLASH_SCENE]:
		add_child(scene.instantiate())
		(get_child(-1) as Node3D).hide()
	set_physics_process(poll_locomotion)

func _exit_tree() -> void:
	if is_hitstopping():
		Engine.time_scale = _prev_time_scale
		_hitstop_until_msec = 0

func _tuning() -> VfxTuningData:
	if tuning == null: tuning = VfxEffect.DEFAULT_TUNING
	return tuning

func bind_wizard(wizard: Node3D) -> void:
	if wizard == null or _wizards.has(wizard.get_instance_id()):
		return
	var stars: TumbleStars = STARS_SCENE.instantiate() as TumbleStars
	stars.tuning = _tuning()
	stars.wearer = wizard.get_node_or_null(^"VisualRoot") as WizardVisual
	wizard.add_child(stars)
	var dust: DustPuff = DUST_SCENE.instantiate() as DustPuff
	dust.tuning = _tuning()
	dust.position = Vector3(0.0, 0.08, 0.0)
	wizard.add_child(dust)
	_wizards[wizard.get_instance_id()] = {"wizard": wizard, "stars": stars,
			"dust": dust, "was_floor": true, "fall": 0.0}
	if wizard.has_signal(&"tumble_started"): wizard.connect(&"tumble_started", _on_tumble_started.bind(wizard))
	if wizard.has_signal(&"tumble_ended"): wizard.connect(&"tumble_ended", _on_tumble_ended.bind(wizard))
func bound_wizard_count() -> int: return _wizards.size()

func bind_arena(arena: Node) -> void:
	if arena == null:
		return
	if arena.has_signal(&"ring_passed") \
			and not arena.is_connected(&"ring_passed", _on_ring_passed):
		arena.connect(&"ring_passed", _on_ring_passed)
	if arena.has_signal(&"body_placed") \
			and not arena.is_connected(&"body_placed", _on_body_placed):
		arena.connect(&"body_placed", _on_body_placed)

func bind_broom(broom: Node3D) -> void:
	if broom == null or broom == _broom:
		return
	_broom = broom
	_turbo = TURBO_SCENE.instantiate() as BroomTurbo
	_turbo.tuning = _tuning()
	broom.add_child(_turbo)
	if broom.has_signal(&"anchor_engaged"): broom.connect(&"anchor_engaged", _on_anchor_engaged)
	if broom.has_signal(&"anchor_released"): broom.connect(&"anchor_released", _on_anchor_released)
	if broom.has_signal(&"impact_wobble"): broom.connect(&"impact_wobble", _on_impact_wobble)

func bind_camera(camera: Camera3D) -> CameraJuice:
	_juice = CameraJuice.new()
	_juice.name = "CameraJuice"
	_juice.tuning = _tuning()
	add_child(_juice)
	_juice.bind(camera)  # sob o rig, ele e o dono; juice so soma
	return _juice

func camera_juice() -> CameraJuice: return _juice

## Turbo manual (teste/demo): rastro + FOV. Com vassoura ligada o
## polling de velocidade sobrescreve a cada tick — ratio e velocidade.
func set_turbo(active: bool, ratio: float = 1.0) -> void:
	if _turbo != null:
		_turbo.set_turbo(active, ratio)
		_turbo.set_speed_ratio(ratio if active else 0.0)
	if _juice != null:
		_juice.set_fov_boost(ratio * _tuning().turbo_fov_deg if active else 0.0)

## Velocidade (m/s) -> ratio 0..1 entre a deriva e a maxima da vassoura.
static func speed_ratio_for(speed: float, data: BroomData) -> float:
	return clampf(inverse_lerp(data.drift_speed, data.max_speed, speed), 0.0, 1.0)

## Hitstop curto: congela o tempo por ~45ms reais (timer ignora o
## time_scale) e restaura o anterior. Nao empilha nem estende.
func hitstop(duration_sec: float = 0.045, scale: float = 0.05) -> void:
	if duration_sec <= 0.0 or not is_inside_tree() or is_hitstopping():
		return
	_prev_time_scale = Engine.time_scale
	Engine.time_scale = clampf(scale, 0.01, 1.0)
	_hitstop_until_msec = Time.get_ticks_msec() + int(duration_sec * 1000.0)
	get_tree().create_timer(duration_sec, true, false, true) \
			.timeout.connect(_end_hitstop)
func is_hitstopping() -> bool: return Time.get_ticks_msec() < _hitstop_until_msec

func _end_hitstop() -> void:
	Engine.time_scale = _prev_time_scale
	_hitstop_until_msec = 0

func play_dust_at(world_position: Vector3, intensity: float = 1.0) -> DustPuff:
	var dust: DustPuff = spawn(DUST_SCENE, world_position) as DustPuff
	dust.play(intensity)
	return dust

func play_fragile_impact_at(world_position: Vector3, intensity: float = 1.0,
		away: Vector3 = Vector3.UP) -> FragileImpact:
	var impact: FragileImpact = spawn(FRAGILE_SCENE, world_position) as FragileImpact
	impact.burst_along(away, intensity)
	return impact

## Shakes this screen in proportion to a hit, and less the farther away it is.
func feel_hit(speed: float, at: Vector3) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if _juice == null or camera == null: return
	_juice.add_shake(_tuning().trauma_of(speed) * clampf(inverse_lerp(
			SHAKE_REACH_M, SHAKE_NEAR_M, camera.global_position.distance_to(at)), 0.0, 1.0))

func play_ring_glow_at(world_position: Vector3,
		intensity: float = 1.0) -> RingGlow:
	var glow: RingGlow = spawn(RING_SCENE, world_position) as RingGlow
	glow.play(intensity)
	return glow

func play_splash_at(world_position: Vector3,
		intensity: float = 1.0) -> AbyssReturnSplash:
	var splash: AbyssReturnSplash = spawn(SPLASH_SCENE, world_position) as AbyssReturnSplash
	splash.play(intensity)
	return splash

func spawn(scene: PackedScene, world_position: Vector3) -> VfxEffect:
	var effect: VfxEffect = scene.instantiate() as VfxEffect
	effect.tuning = _tuning()
	effect.auto_free = true
	add_child(effect)
	effect.global_position = world_position
	return effect

func _on_tumble_started(duration: float, _dir: Vector3, wizard: Node3D) -> void:
	_stars_of(wizard).play(duration)
	play_dust_at(wizard.global_position + Vector3(0.0, 0.08, 0.0), 1.1)
	if wizard is RemoteWizard: return  # someone else's fall does not shake this screen
	if _juice != null: _juice.kick_fov(-2.5)
	hitstop(0.05)

func _on_tumble_ended(wizard: Node3D) -> void:
	_stars_of(wizard).stop()

func _stars_of(wizard: Node3D) -> TumbleStars:
	return (_wizards[wizard.get_instance_id()] as Dictionary)["stars"] as TumbleStars

func _on_ring_passed(_ring_index: int, body: Node3D) -> void:
	if body != null: play_ring_glow_at(body.global_position + Vector3(0.0, 0.6, 0.0))
	if _juice != null: _juice.kick_fov(2.0)

func _on_body_placed(body: Node3D, return_point: Vector3, reason: BodySnapshot.Move) -> void:
	if reason != BodySnapshot.Move.FELL: return
	play_splash_at(return_point + Vector3(0.0, 0.05, 0.0))
	# The broom brings its crew back; a hat or an item comes back alone, and nobody feels it.
	if _juice != null and (body is WizardPlayer or body == _broom): _juice.add_shake(0.22)

func _on_anchor_engaged() -> void:
	if _broom == null: return
	play_dust_at(_broom.global_position + Vector3(0.0, -0.25, 0.0), 0.9)
	feel_hit(_sink_speed, _broom.global_position)

func _on_anchor_released() -> void:
	if _broom != null: play_dust_at(_broom.global_position + Vector3(0.0, -0.25, 0.0), 0.6)

## Colisao da vassoura: shake proporcional + hitstop curto no impacto forte.
func _on_impact_wobble(speed: float) -> void:
	feel_hit(speed, _broom.global_position)
	if speed >= 4.0: hitstop(clampf(0.03 + speed * 0.004, 0.03, 0.07))

func _on_fragile_hit(at: Vector3, change: Vector3) -> void:
	play_fragile_impact_at(at, clampf(change.length() / 8.0, 0.5, 2.0), change)
	feel_hit(change.length() * CRATE_WEIGHT, at)

func _physics_process(delta: float) -> void:
	for id: int in _wizards.keys():
		if is_instance_id_valid(id):
			_poll_wizard(_wizards[id] as Dictionary)
		else:
			_wizards.erase(id)
	_poll_broom_speed(delta)
	_fragile_hits.poll(get_tree().get_nodes_in_group(&"grabbable"))

func _poll_wizard(entry: Dictionary) -> void:
	var wizard: Node3D = entry.get("wizard") as Node3D
	var on_floor: bool = bool(wizard.call(&"is_grounded"))
	var velocity: Variant = wizard.get("velocity")
	var vel: Vector3 = velocity if velocity is Vector3 else Vector3.ZERO
	var fall: float = float(entry.get("fall", 0.0))
	if not on_floor:
		fall = maxf(fall, -vel.y)
	elif not bool(entry.get("was_floor", true)):
		if fall >= land_dust_min_fall:
			play_dust_at(wizard.global_position + Vector3(0.0, 0.08, 0.0),
					clampf(fall / 6.0, 0.4, 1.8))
		fall = 0.0
	entry["fall"] = fall
	entry["was_floor"] = on_floor
	var flat_speed: float = Vector2(vel.x, vel.z).length()
	(entry["dust"] as DustPuff).set_running(
			on_floor and flat_speed >= run_dust_min_speed, vel)

## Rastro/speedlines/FOV seguem a velocidade real: turbo ligado com vassoura lenta =
## pouco efeito. The lines outlast the turbo, but wait for a speed that the throttle alone
## never reaches, so that at cruise nothing looks like turbo.
func _poll_broom_speed(delta: float) -> void:
	if _broom == null or not is_instance_valid(_broom) or _turbo == null:
		return
	var velocity: Variant = _broom.get("linear_velocity")
	var data: BroomData = _broom.get("data") as BroomData
	if not (velocity is Vector3) or data == null or not _broom.has_method(&"is_turbo_active"):
		return
	var speed: float = (velocity as Vector3).length()
	# The ground has already stopped the broom by the time it anchors.
	_sink_speed = maxf(_sink_speed * exp(-4.0 * delta), -(velocity as Vector3).y)
	var ratio: float = speed_ratio_for(speed, data)
	var active: bool = bool(_broom.call(&"is_turbo_active"))
	_turbo.set_turbo(active, ratio)
	_turbo.set_speed_ratio(ratio if speed > data.cruise_speed else 0.0)
	if _juice != null:
		_juice.set_fov_boost(ratio * _tuning().turbo_fov_deg if active else 0.0)

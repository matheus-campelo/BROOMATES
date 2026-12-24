class_name AudioDirector
extends Node3D
## Juice sonoro procedural (sem autoload/asset). Arvore: AudioDirector >
## pool 3D + TurboLoop (bus SFX) + AudioMix (buses/UI/ambience/music).
## bind_world liga P1 E P2 + vassoura + arena (duck-typed, idempotente).
## Amount do turbo = VELOCIDADE, nunca a carga. Detalhes no README.

signal sfx_played(sfx_id: StringName); signal turbo_changed(active: bool)
const FOOTSTEP_VARIANTS: int = 4; const TURBO_MIN_SPEED: float = 5.5
const CRUISE_SPEED: float = 1.5; const FALLBACK_MAX_SPEED: float = 10.0
@export var bank: SfxBankData = preload("res://data/audio/sfx_bank.tres")
@export_range(4, 24) var pool_size: int = 12
@export_range(-24.0, 0.0) var master_volume_db: float = -3.0
@export_range(10.0, 120.0) var max_distance_m: float = 45.0
@export var auto_turbo: bool = true; @export var beds_enabled: bool = true
var _streams: Dictionary = {}; var _recipes: Dictionary = {}; var _footsteps: Array[AudioStreamWAV] = []
var _pool: Array[AudioStreamPlayer3D] = []; var _next_player: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _mix: AudioMix = null; var _turbo_player: AudioStreamPlayer3D
var _turbo_on: bool = false; var _turbo_amount: float = 0.0; var _turbo_level: float = 0.0
var _turbo_flag: bool = false; var _turbo_from_signal: bool = false; var _was_hot: bool = false
var _wizards: Array[CharacterBody3D] = []
var _loco: Dictionary = {}; var _bound: Dictionary = {}  # estado/binds por id
var _broom: RigidBody3D; var _step_index: int = 0
func _ready() -> void: _rng.randomize(); _build()
func _process(delta: float) -> void:
	if _broom != null and is_instance_valid(_broom):
		if _turbo_player != null: _turbo_player.global_position = _broom.global_position
		# Amount sempre da velocidade; o sinal so diz ligado/desligado.
		var speed: float = _broom.linear_velocity.length()
		var amount: float = speed_ratio_for(speed, _broom_max_speed())
		if _turbo_from_signal:
			_set_turbo_target(_turbo_flag, amount)
		elif auto_turbo:
			var anchored: bool = _broom.has_method(&"is_anchored") \
					and bool(_broom.call(&"is_anchored"))
			_set_turbo_target(not anchored and speed > TURBO_MIN_SPEED, amount)
		if _mix != null: _mix.set_intensity(amount if _turbo_on else amount * 0.4)
	_update_turbo(delta)

static func speed_ratio_for(speed: float, max_speed: float) -> float:
	return clampf((speed - CRUISE_SPEED) / maxf(max_speed - CRUISE_SPEED, 0.1), 0.0, 1.0)
func _broom_max_speed() -> float:
	if _broom != null:
		var data: Variant = _broom.get("data")
		if data is Resource and (data as Resource).get("max_speed") != null:
			return float((data as Resource).get("max_speed"))
	return FALLBACK_MAX_SPEED

func _physics_process(delta: float) -> void:
	for wizard: CharacterBody3D in _wizards:
		if wizard != null and is_instance_valid(wizard): _poll_wizard(wizard, delta)
func _poll_wizard(wizard: CharacterBody3D, delta: float) -> void:
	var state: Dictionary = _loco.get(wizard.get_instance_id(), {}) as Dictionary
	if _flag(wizard, &"is_seated") or _flag(wizard, &"is_tumbled"):
		state["primed"] = false; _loco[wizard.get_instance_id()] = state; return
	var on_floor: bool = wizard.is_on_floor()
	var velocity: Vector3 = wizard.velocity
	var h_speed: float = Vector2(velocity.x, velocity.z).length()
	if not bool(state.get("primed", false)):
		_loco[wizard.get_instance_id()] = {"primed": true, "was_floor": on_floor, "fall_vy": velocity.y, "stride": 0.0}
		return
	var was_floor: bool = bool(state.get("was_floor", true))
	var fall_vy: float = float(state.get("fall_vy", 0.0))
	var stride: float = float(state.get("stride", 0.0))
	if was_floor and not on_floor and velocity.y > 2.5:
		play_at(&"jump", wizard.global_position, clampf(velocity.y / 6.2, 0.5, 1.2))
		play_at(&"effort_light", wizard.global_position, 0.55)
	if not on_floor:
		fall_vy = minf(fall_vy, velocity.y)
	elif not was_floor and fall_vy < -2.0:
		var impact: float = clampf(absf(fall_vy) / 9.0, 0.35, 1.4)
		play_at(&"land", wizard.global_position, impact, lerpf(1.05, 0.8, impact / 1.4))
		fall_vy = 0.0; stride = 0.0
	if on_floor and h_speed > 1.2:
		stride += h_speed * delta
		var stride_len: float = lerpf(2.0, 2.9, clampf((h_speed - 5.0) / 3.5, 0.0, 1.0))
		if stride >= stride_len:
			stride = 0.0; play_footstep(wizard.global_position, h_speed / 5.2)
	_loco[wizard.get_instance_id()] = {"primed": true, "was_floor": on_floor, "fall_vy": fall_vy, "stride": stride}

func play_at(sfx_id: StringName, at_position: Vector3, intensity: float = 1.0,
		pitch_mult: float = 1.0) -> bool:
	_build()
	var stream: AudioStreamWAV = _streams.get(sfx_id) as AudioStreamWAV
	var recipe: SfxRecipeData = _recipes.get(sfx_id) as SfxRecipeData
	if stream == null or recipe == null:
		push_warning("AudioDirector: SFX desconhecido: %s" % sfx_id); return false
	return _play_stream(stream, recipe, at_position, intensity, pitch_mult, sfx_id)
func play_local(sfx_id: StringName, intensity: float = 1.0) -> bool:
	return play_at(sfx_id, global_position, intensity)

func play_ui(sfx_id: StringName, intensity: float = 1.0,
		pitch_mult: float = 1.0) -> bool:
	_build()
	var stream: AudioStreamWAV = _streams.get(sfx_id) as AudioStreamWAV
	var recipe: SfxRecipeData = _recipes.get(sfx_id) as SfxRecipeData
	if stream == null or recipe == null or _mix == null:
		push_warning("AudioDirector: UI SFX desconhecido: %s" % sfx_id); return false
	var gain_db: float = clampf(linear_to_db(clampf(intensity, 0.05, 1.6)), -14.0, 4.0)
	var ok: bool = _mix.play_ui(stream, minf(recipe.volume_db + master_volume_db + gain_db, -2.0), pitch_mult)
	if ok: sfx_played.emit(sfx_id)
	return ok

func play_footstep(at_position: Vector3, speed_ratio: float = 1.0) -> bool:
	_build()
	var recipe: SfxRecipeData = _recipes.get(&"footstep") as SfxRecipeData
	if recipe == null or _footsteps.is_empty(): return false
	_step_index = (_step_index + 1) % _footsteps.size()
	var pitch: float = 0.92 + 0.12 * clampf(speed_ratio, 0.4, 1.8)
	return _play_stream(_footsteps[_step_index], recipe, at_position, clampf(speed_ratio, 0.45, 1.3), pitch, &"footstep")

func set_turbo(active: bool, amount: float = 1.0) -> void:
	_build(); _set_turbo_target(active, clampf(amount, 0.0, 1.0))
func is_turbo_active() -> bool: return _turbo_on
func get_turbo_amount() -> float: return _turbo_amount
func bound_wizard_count() -> int: return _wizards.size()
func beds_playing() -> bool: return _mix != null and _mix.beds_playing()
func has_sfx(sfx_id: StringName) -> bool: _build(); return _streams.has(sfx_id)
func sfx_ids() -> Array[StringName]:
	_build()
	var ids: Array[StringName] = []
	for key: Variant in _streams.keys(): ids.append(key as StringName)
	ids.sort(); return ids
func get_stream(sfx_id: StringName) -> AudioStreamWAV:
	_build(); return _streams.get(sfx_id) as AudioStreamWAV

func bind_world(world: Node) -> int:
	var binds: int = 0
	for wizard_name: StringName in [&"WizardPlayer", &"WizardPlayerP2"]:
		var wizard: CharacterBody3D = world.get_node_or_null(NodePath(wizard_name)) as CharacterBody3D
		if wizard == null: continue
		bind_wizard(wizard); binds += 1
		var hands: Node = wizard.get_node_or_null(^"HandsController")
		if hands != null: bind_hands(hands, wizard); binds += 1
		var seat: Node = wizard.get_node_or_null(^"SeatController")
		if seat != null: bind_seat(seat, wizard); binds += 1
	var broom: RigidBody3D = world.get_node_or_null(^"Broom") as RigidBody3D
	if broom != null: bind_broom(broom); binds += 1
	var arena: Node = world.get_node_or_null(^"GreyboxArena")
	if arena != null: bind_arena(arena); binds += 1
	return binds
func bind_wizard(wizard: CharacterBody3D) -> void:
	if wizard == null or not _claim(&"wizard", wizard): return
	_wizards.append(wizard)
	_connect(wizard, &"tumble_started", func(_d: float, _dir: Vector3) -> void:
		play_at(&"tumble", wizard.global_position, 1.0); play_at(&"effort_grunt", wizard.global_position, 0.8))
	_connect(wizard, &"cosmetic_detached", func(slot: StringName, prop: Node3D) -> void:
		play_at(&"hat_detach" if slot == &"hat" else &"beard_detach", prop.global_position, 1.0))
	_connect(wizard, &"tumble_ended", func() -> void: play_at(&"land", wizard.global_position, 0.45, 1.1))
func bind_hands(hands: Node, owner: Node3D) -> void:
	if hands == null or not _claim(&"hands", hands): return
	_connect(hands, &"item_grabbed", func(body: RigidBody3D, weight: int) -> void:
		play_at(&"grab", body.global_position, 0.8 + 0.35 * float(weight))
		play_at(&"effort_grunt" if weight >= 2 else &"effort_light", owner.global_position, 0.9 if weight >= 2 else 0.5))
	_connect(hands, &"item_released", func(body: RigidBody3D) -> void:
		var speed: float = body.linear_velocity.length()
		if speed > 3.0:
			play_at(&"throw", owner.global_position, clampf(speed / 12.0, 0.5, 1.3))
			play_at(&"effort_light", owner.global_position, 0.7)
		else:
			play_at(&"grab", body.global_position, 0.5, 0.8))
	_connect(hands, &"cosmetic_reattached", func(_slot: StringName) -> void: play_at(&"grab", owner.global_position, 0.9, 1.35))
func bind_seat(seat: Node, owner: Node3D) -> void:
	if seat == null or not _claim(&"seat", seat): return
	_connect(seat, &"boarded", func(_index: int) -> void:
		play_at(&"board", owner.global_position, 1.0); play_ui(&"ui_confirm", 0.7))
	_connect(seat, &"disembarked", func() -> void:
		play_at(&"disembark", owner.global_position, 1.0); play_ui(&"ui_click", 0.7))
	for denied: StringName in [&"board_denied", &"disembark_denied"]:
		_connect(seat, denied, func(_reason: StringName) -> void: play_ui(&"ui_denied", 0.9))
func bind_broom(broom: RigidBody3D) -> void:
	if broom == null or not _claim(&"broom", broom): return
	_broom = broom
	_connect(broom, &"anchor_engaged", func() -> void: play_at(&"anchor", broom.global_position, 1.0))
	_connect(broom, &"anchor_released", func() -> void: play_at(&"anchor_release", broom.global_position, 1.0))
	# Carga ignorada: amount vem da velocidade no _process.
	_connect(broom, &"turbo_state_changed", func(_c: float, active: bool, hot: bool) -> void:
		_turbo_from_signal = true; _turbo_flag = active
		if hot and not _was_hot: play_ui(&"ui_denied", 0.8, 0.85)
		_was_hot = hot)
func bind_arena(arena: Node) -> void:
	if arena == null or not _claim(&"arena", arena): return
	_connect(arena, &"ring_passed", func(_index: int, body: Node3D) -> void: play_at(&"ring_success", body.global_position, 1.0))
	_connect(arena, &"body_returned", func(_body: Node3D, at: Vector3) -> void: play_at(&"abyss_return", at, 1.0))
func _claim(kind: StringName, node: Node) -> bool:
	var key: String = "%s:%d" % [kind, node.get_instance_id()]
	if _bound.has(key): return false
	_bound[key] = true; return true
func _connect(source: Node, signal_name: StringName, handler: Callable) -> void:
	if source.has_signal(signal_name): source.connect(signal_name, handler)
func _flag(node: Node, method: StringName) -> bool:
	return node.has_method(method) and bool(node.call(method))
func _build() -> void:
	if not _streams.is_empty() or bank == null: return
	AudioMix.ensure_buses()
	for recipe: SfxRecipeData in bank.recipes:
		if recipe == null: continue
		_recipes[recipe.id] = recipe
		_streams[recipe.id] = SfxSynth.render(recipe, int(hash(recipe.id)) & 0xFFFF)
	var footstep: SfxRecipeData = _recipes.get(&"footstep") as SfxRecipeData
	if footstep != null:
		for variant: int in FOOTSTEP_VARIANTS: _footsteps.append(SfxSynth.render(footstep, 1000 + variant * 7919))
	for i: int in pool_size: _pool.append(_make_player("OneShot%d" % i))
	_turbo_player = _make_player("TurboLoop")
	_turbo_player.stream = _streams.get(&"turbo_loop") as AudioStreamWAV
	_turbo_player.volume_db = -60.0
	_mix = AudioMix.new(); _mix.name = "AudioMix"; add_child(_mix)
	_mix.setup(beds_enabled)
func _make_player(player_name: String) -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.name = player_name; player.unit_size = 4.0
	player.max_distance = max_distance_m; player.max_db = 0.0
	player.bus = &"SFX"
	add_child(player); return player
func _play_stream(stream: AudioStreamWAV, recipe: SfxRecipeData, at_position: Vector3,
		intensity: float, pitch_mult: float, sfx_id: StringName) -> bool:
	var player: AudioStreamPlayer3D = _claim_player()
	player.stream = stream; player.global_position = at_position
	var jitter: float = 1.0 + _rng.randf_range(-recipe.pitch_jitter, recipe.pitch_jitter)
	player.pitch_scale = clampf(jitter * pitch_mult, 0.5, 1.8)
	var gain_db: float = clampf(linear_to_db(clampf(intensity, 0.05, 1.6)), -14.0, 4.0)
	player.volume_db = minf(recipe.volume_db + master_volume_db + gain_db, -2.0)
	player.play(); sfx_played.emit(sfx_id)
	return true
func _claim_player() -> AudioStreamPlayer3D:
	for offset: int in _pool.size():
		var index: int = (_next_player + offset) % _pool.size()
		if not _pool[index].playing:
			_next_player = (index + 1) % _pool.size()
			return _pool[index]
	var stolen: AudioStreamPlayer3D = _pool[_next_player]
	_next_player = (_next_player + 1) % _pool.size()
	return stolen
func _set_turbo_target(active: bool, amount: float) -> void:
	_turbo_amount = clampf(amount, 0.0, 1.0)
	if _turbo_on != active:
		_turbo_on = active; turbo_changed.emit(active)
func _update_turbo(delta: float) -> void:
	if _turbo_player == null: return
	var target: float = _turbo_amount if _turbo_on else 0.0
	_turbo_level = move_toward(_turbo_level, target, delta * 2.5)
	if _turbo_level <= 0.01:
		if _turbo_player.playing: _turbo_player.stop()
		return
	var recipe: SfxRecipeData = _recipes.get(&"turbo_loop") as SfxRecipeData
	var base_db: float = recipe.volume_db if recipe != null else -14.0
	_turbo_player.volume_db = minf(base_db + master_volume_db + linear_to_db(maxf(_turbo_level, 0.001)), -2.0)
	_turbo_player.pitch_scale = 0.82 + 0.55 * _turbo_amount
	if not _turbo_player.playing: _turbo_player.play()

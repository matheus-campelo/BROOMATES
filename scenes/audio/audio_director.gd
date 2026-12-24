class_name AudioDirector
extends Node3D
## Juice sonoro procedural (sem autoload/asset). Arvore: AudioDirector >
## pool 3D + TurboLoop (bus SFX) + AudioMix (buses/UI/ambience/music).
## bind_world liga P1 E P2 + vassoura + arena (AudioBinder);
## locomocao em AudioLocomotionPoller, turbo em AudioTurboLoop.

signal sfx_played(sfx_id: StringName)
signal turbo_changed(active: bool)

const FOOTSTEP_VARIANTS: int = 4
const TURBO_MIN_SPEED: float = 5.5
const CRUISE_SPEED: float = 1.5
const FALLBACK_MAX_SPEED: float = 10.0

@export var bank: SfxBankData = preload("res://data/audio/sfx_bank.tres")
@export_range(4, 24) var pool_size: int = 12
@export_range(-24.0, 0.0) var master_volume_db: float = -3.0
@export_range(10.0, 120.0) var max_distance_m: float = 45.0
@export var auto_turbo: bool = true
@export var beds_enabled: bool = true

var _streams: Dictionary = {}
var _recipes: Dictionary = {}
var _footsteps: Array[AudioStreamWAV] = []
var _pool: Array[AudioStreamPlayer3D] = []
var _next_player: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _mix: AudioMix = null
var _turbo: AudioTurboLoop = null
var _broom: RigidBody3D
var _step_index: int = 0
var _binder: AudioBinder = null
var _poller: AudioLocomotionPoller = null

func _ready() -> void:
	_rng.randomize()
	_build()

func _process(delta: float) -> void:
	if _broom != null and is_instance_valid(_broom):
		_get_turbo().follow(_broom.global_position)
		# Amount sempre da velocidade; o sinal so diz ligado/desligado.
		var speed: float = _broom.linear_velocity.length()
		var amount: float = speed_ratio_for(speed, _broom_max_speed())
		var anchored: bool = _broom.has_method(&"is_anchored") \
				and bool(_broom.call(&"is_anchored"))
		_get_turbo().drive(amount, speed, anchored, auto_turbo,
				TURBO_MIN_SPEED)
		if _mix != null:
			_mix.set_intensity(amount if _get_turbo().is_active()
					else amount * 0.4)
	var recipe: SfxRecipeData = _recipes.get(&"turbo_loop") as SfxRecipeData
	_get_turbo().update(delta,
			recipe.volume_db if recipe != null else -14.0, master_volume_db)

static func speed_ratio_for(speed: float, max_speed: float) -> float:
	return clampf((speed - CRUISE_SPEED) / maxf(max_speed - CRUISE_SPEED, 0.1),
			0.0, 1.0)

func _broom_max_speed() -> float:
	if _broom != null:
		var data: Variant = _broom.get("data")
		if data is Resource and (data as Resource).get("max_speed") != null:
			return float((data as Resource).get("max_speed"))
	return FALLBACK_MAX_SPEED

func _physics_process(delta: float) -> void:
	_get_poller().poll_all(delta)

func play_at(sfx_id: StringName, at_position: Vector3, intensity: float = 1.0,
		pitch_mult: float = 1.0) -> bool:
	_build()
	var stream: AudioStreamWAV = _streams.get(sfx_id) as AudioStreamWAV
	var recipe: SfxRecipeData = _recipes.get(sfx_id) as SfxRecipeData
	if stream == null or recipe == null:
		push_warning("AudioDirector: SFX desconhecido: %s" % sfx_id)
		return false
	return _play_stream(stream, recipe, at_position, intensity, pitch_mult,
			sfx_id)

func play_local(sfx_id: StringName, intensity: float = 1.0) -> bool:
	return play_at(sfx_id, global_position, intensity)

func play_ui(sfx_id: StringName, intensity: float = 1.0,
		pitch_mult: float = 1.0) -> bool:
	_build()
	var stream: AudioStreamWAV = _streams.get(sfx_id) as AudioStreamWAV
	var recipe: SfxRecipeData = _recipes.get(sfx_id) as SfxRecipeData
	if stream == null or recipe == null or _mix == null:
		push_warning("AudioDirector: UI SFX desconhecido: %s" % sfx_id)
		return false
	var gain_db: float = clampf(linear_to_db(clampf(intensity, 0.05, 1.6)),
			-14.0, 4.0)
	var ok: bool = _mix.play_ui(stream,
			minf(recipe.volume_db + master_volume_db + gain_db, -2.0), pitch_mult)
	if ok:
		sfx_played.emit(sfx_id)
	return ok

func play_footstep(at_position: Vector3, speed_ratio: float = 1.0) -> bool:
	_build()
	var recipe: SfxRecipeData = _recipes.get(&"footstep") as SfxRecipeData
	if recipe == null or _footsteps.is_empty():
		return false
	_step_index = (_step_index + 1) % _footsteps.size()
	var pitch: float = 0.92 + 0.12 * clampf(speed_ratio, 0.4, 1.8)
	return _play_stream(_footsteps[_step_index], recipe, at_position,
			clampf(speed_ratio, 0.45, 1.3), pitch, &"footstep")

func set_turbo(active: bool, amount: float = 1.0) -> void:
	_build()
	_get_turbo().set_target(active, amount)

func is_turbo_active() -> bool: return _get_turbo().is_active()
func get_turbo_amount() -> float: return _get_turbo().amount()
func bound_wizard_count() -> int: return _get_poller().wizard_count()
func beds_playing() -> bool: return _mix != null and _mix.beds_playing()

func has_sfx(sfx_id: StringName) -> bool:
	_build()
	return _streams.has(sfx_id)

func sfx_ids() -> Array[StringName]:
	_build()
	var ids: Array[StringName] = []
	for key: Variant in _streams.keys():
		ids.append(key as StringName)
	ids.sort()
	return ids

func get_stream(sfx_id: StringName) -> AudioStreamWAV:
	_build()
	return _streams.get(sfx_id) as AudioStreamWAV

# --- Binds (fiacao em AudioBinder; API publica preservada) ----------------

func bind_world(world: Node) -> int:
	return _get_binder().bind_world(world)

func bind_wizard(wizard: CharacterBody3D) -> void:
	_get_binder().bind_wizard(wizard)

func bind_hands(hands: Node, owner: Node3D) -> void:
	_get_binder().bind_hands(hands, owner)

func bind_seat(seat: Node, owner: Node3D) -> void:
	_get_binder().bind_seat(seat, owner)

func bind_broom(broom: RigidBody3D) -> void:
	_get_binder().bind_broom(broom)

func bind_arena(arena: Node) -> void:
	_get_binder().bind_arena(arena)

## Chamado pelo AudioBinder ao ligar um mago (polling de locomocao).
func register_wizard(wizard: CharacterBody3D) -> void:
	_get_poller().register_wizard(wizard)

## Chamado pelo AudioBinder ao ligar a vassoura (turbo por velocidade).
func register_broom(broom: RigidBody3D) -> void:
	_broom = broom

## Sinal turbo_state_changed da vassoura via AudioBinder: so o
## ligado/desligado e o aviso de superaquecimento; amount e velocidade.
func on_broom_turbo_signal(active: bool, hot: bool) -> void:
	if _get_turbo().on_broom_signal(active, hot):
		play_ui(&"ui_denied", 0.8, 0.85)

func _get_binder() -> AudioBinder:
	if _binder == null:
		_binder = AudioBinder.new(self)
	return _binder

func _get_poller() -> AudioLocomotionPoller:
	if _poller == null:
		_poller = AudioLocomotionPoller.new(self)
	return _poller

func _get_turbo() -> AudioTurboLoop:
	if _turbo == null:
		_turbo = AudioTurboLoop.new()
		_turbo.turbo_changed.connect(
				func(active: bool) -> void: turbo_changed.emit(active))
	return _turbo

func _build() -> void:
	if not _streams.is_empty() or bank == null:
		return
	AudioMix.ensure_buses()
	for recipe: SfxRecipeData in bank.recipes:
		if recipe == null:
			continue
		_recipes[recipe.id] = recipe
		_streams[recipe.id] = SfxSynth.render(recipe,
				int(hash(recipe.id)) & 0xFFFF)
	var footstep: SfxRecipeData = _recipes.get(&"footstep") as SfxRecipeData
	if footstep != null:
		for variant: int in FOOTSTEP_VARIANTS:
			_footsteps.append(SfxSynth.render(footstep, 1000 + variant * 7919))
	for i: int in pool_size:
		_pool.append(_make_player("OneShot%d" % i))
	_get_turbo().attach(_make_player("TurboLoop"),
			_streams.get(&"turbo_loop") as AudioStreamWAV)
	_mix = AudioMix.new()
	_mix.name = "AudioMix"
	add_child(_mix)
	_mix.setup(beds_enabled)

func _make_player(player_name: String) -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.name = player_name
	player.unit_size = 4.0
	player.max_distance = max_distance_m
	player.max_db = 0.0
	player.bus = &"SFX"
	add_child(player)
	return player

func _play_stream(stream: AudioStreamWAV, recipe: SfxRecipeData,
		at_position: Vector3, intensity: float, pitch_mult: float,
		sfx_id: StringName) -> bool:
	var player: AudioStreamPlayer3D = _claim_player()
	player.stream = stream
	player.global_position = at_position
	var jitter: float = 1.0 + _rng.randf_range(-recipe.pitch_jitter,
			recipe.pitch_jitter)
	player.pitch_scale = clampf(jitter * pitch_mult, 0.5, 1.8)
	var gain_db: float = clampf(linear_to_db(clampf(intensity, 0.05, 1.6)),
			-14.0, 4.0)
	player.volume_db = minf(recipe.volume_db + master_volume_db + gain_db, -2.0)
	player.play()
	sfx_played.emit(sfx_id)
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

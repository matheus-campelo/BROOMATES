class_name AudioTurboLoop
extends RefCounted
## Loop sonoro do turbo (extraido do AudioDirector pelo teto de
## linhas): estado ligado/amount/nivel com fade, player 3D filho do
## diretor (nome TurboLoop preservado). Amount = VELOCIDADE da
## vassoura, nunca a carga: o sinal turbo_state_changed so informa
## ligado/desligado e superaquecimento (borda devolvida ao diretor
## p/ tocar o aviso de UI).

signal turbo_changed(active: bool)

var _player: AudioStreamPlayer3D = null
var _on: bool = false
var _amount: float = 0.0
var _level: float = 0.0
var _flag: bool = false
var _from_signal: bool = false
var _was_hot: bool = false


func attach(player: AudioStreamPlayer3D, stream: AudioStreamWAV) -> void:
	_player = player
	_player.stream = stream
	_player.volume_db = -60.0


func is_active() -> bool:
	return _on


func amount() -> float:
	return _amount


func follow(at_position: Vector3) -> void:
	if _player != null:
		_player.global_position = at_position


## Drive por frame a partir da velocidade: com sinal da vassoura, o
## flag manda no ligado; sem sinal, auto_turbo decide pelo limiar.
func drive(speed_amount: float, speed: float, anchored: bool,
		auto_turbo: bool, min_speed: float) -> void:
	if _from_signal:
		set_target(_flag, speed_amount)
	elif auto_turbo:
		set_target(not anchored and speed > min_speed, speed_amount)


func set_target(active: bool, target_amount: float) -> void:
	_amount = clampf(target_amount, 0.0, 1.0)
	if _on != active:
		_on = active
		turbo_changed.emit(active)


## Sinal da vassoura: retorna true na borda de superaquecimento.
func on_broom_signal(active: bool, hot: bool) -> bool:
	_from_signal = true
	_flag = active
	var hot_edge: bool = hot and not _was_hot
	_was_hot = hot
	return hot_edge


func update(delta: float, recipe_volume_db: float,
		master_volume_db: float) -> void:
	if _player == null:
		return
	var target: float = _amount if _on else 0.0
	_level = move_toward(_level, target, delta * 2.5)
	if _level <= 0.01:
		if _player.playing:
			_player.stop()
		return
	_player.volume_db = minf(recipe_volume_db + master_volume_db
			+ linear_to_db(maxf(_level, 0.001)), -2.0)
	_player.pitch_scale = 0.82 + 0.55 * _amount
	if not _player.playing:
		_player.play()

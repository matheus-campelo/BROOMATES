class_name WizardStamina
extends RefCounted
## Estamina do sprint do mago (extraido de wizard_player.gd pelo teto de
## linhas, mesmo padrao de BroomFeel/BroomCrew): logica pura sem cena.
## O mago alimenta com delta + intencao de sprint e le se o sprint esta
## ativo; sinal e HUD continuam no mago, que repassa `changed`.
##
## Regras: sprint drena; soltar regenera apos o delay; zerar exaure e o
## sprint so volta ao regenerar ate o limiar de recuperacao (histerese:
## sem isso, segurar Shift com a barra vazia piscaria sprint a cada tick).

signal changed(current: float, max_value: float)

const WINDED_BELOW: float = 0.35

var _max_value: float = 100.0
var _drain_rate: float = 24.0
var _regen_rate: float = 18.0
var _regen_delay: float = 0.8
var _recover_threshold: float = 15.0
var _current: float = 100.0
var _regen_timer: float = 0.0
var _exhausted: bool = false


## Numeros vem dos exports do WizardPlayer (tuning na cena, nao aqui).
func setup(max_value: float, drain_rate: float, regen_rate: float,
		regen_delay: float, recover_threshold: float) -> void:
	_max_value = maxf(max_value, 1.0)
	_drain_rate = drain_rate
	_regen_rate = regen_rate
	_regen_delay = regen_delay
	_recover_threshold = recover_threshold
	_current = _max_value
	_regen_timer = 0.0
	_exhausted = false


func current() -> float:
	return _current


func max_value() -> float:
	return _max_value


func is_exhausted() -> bool:
	return _exhausted


## Out of breath for others to hear, from a while before the sprint ends until most of
## it is back.
func is_winded() -> bool:
	return _current < _max_value * WINDED_BELOW


## Avanca um tick; retorna true se o sprint esta ativo neste tick.
func update(delta: float, wants_sprint: bool) -> bool:
	var prev: float = _current
	var sprinting: bool = wants_sprint and not _exhausted and _current > 0.0
	if sprinting:
		_current = maxf(0.0, _current - _drain_rate * delta)
		_regen_timer = _regen_delay
		_exhausted = _current <= 0.0
	else:
		_regen_timer = maxf(0.0, _regen_timer - delta)
		if _regen_timer <= 0.0:
			_current = minf(_max_value, _current + _regen_rate * delta)
		if _exhausted and _current >= _recover_threshold:
			_exhausted = false
	if absf(_current - prev) > 0.001:
		changed.emit(_current, _max_value)
	return sprinting

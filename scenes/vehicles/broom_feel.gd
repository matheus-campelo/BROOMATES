class_name BroomFeel
extends RefCounted
## Componente de feel da vassoura (extraido de broom.gd pelo teto de linhas):
## carga/superaquecimento do turbo e wobble comico de impacto. Logica pura
## sem cena: Broom alimenta com delta/input e le o resultado; sinais e
## fisica ficam no Broom. Numeros vem do BroomData (data/brooms/).

const WOBBLE_DURATION_S: float = 0.9
const WOBBLE_COOLDOWN_S: float = 1.3
const WOBBLE_FREQ: float = 22.0

var turbo_charge: float = 1.0
var turbo_active: bool = false
var turbo_overheated: bool = false

var _wobble_time: float = 0.0
var _wobble_amp: float = 0.0
var _wobble_phase: float = 0.0
var _impact_cooldown: float = 0.0


## Avanca a carga do turbo. Segurar com carga esgotada superaquece e trava
## o turbo ate soltar o botao e recarregar ate turbo_recover_charge: o
## custo e legivel (soltar para esfriar), nunca um corte opaco. Ancorada
## recarrega em dobro (regen_multiplier), premiando pousar para recuperar.
func update_turbo(delta: float, requested: bool, data: BroomData,
		regen_multiplier: float = 1.0) -> void:
	if requested and not turbo_overheated and turbo_charge > 0.0:
		turbo_active = true
		turbo_charge = maxf(turbo_charge - data.turbo_drain_per_s * delta, 0.0)
		if turbo_charge <= 0.0:
			turbo_active = false
			turbo_overheated = true
	elif not requested:
		turbo_active = false
		turbo_charge = minf(turbo_charge
				+ data.turbo_regen_per_s * regen_multiplier * delta, 1.0)
		if turbo_overheated and turbo_charge >= data.turbo_recover_charge:
			turbo_overheated = false
	else:
		# Superaquecida com o botao segurado: nao recarrega nem reativa.
		turbo_active = false


## Registra um impacto; retorna true se gerou wobble (acima do limiar do
## BroomData e fora do cooldown, para deslizar na parede nao virar stunlock).
func trigger_wobble(impact_speed: float, data: BroomData) -> bool:
	if impact_speed < data.impact_wobble_speed or _impact_cooldown > 0.0:
		return false
	_wobble_amp = clampf(0.12 + (impact_speed - data.impact_wobble_speed) * 0.035,
			0.12, 0.34)
	_wobble_time = WOBBLE_DURATION_S
	_wobble_phase = 0.0
	_impact_cooldown = WOBBLE_COOLDOWN_S
	return true


func update_wobble(delta: float) -> void:
	_wobble_time = maxf(_wobble_time - delta, 0.0)
	_impact_cooldown = maxf(_impact_cooldown - delta, 0.0)
	if _wobble_time > 0.0:
		_wobble_phase += delta * WOBBLE_FREQ


func is_wobbling() -> bool:
	return _wobble_time > 0.0


## Oscilacao de roll (rad) a somar no alvo da auto-estabilizacao: balanca
## e decai sozinha, sem espiral e sem travar input (falha comica segura).
func wobble_roll() -> float:
	return sin(_wobble_phase) * _wobble_amp * _decay()


func wobble_pitch() -> float:
	return cos(_wobble_phase * 0.83) * _wobble_amp * 0.6 * _decay()


func _decay() -> float:
	return clampf(_wobble_time / WOBBLE_DURATION_S, 0.0, 1.0)

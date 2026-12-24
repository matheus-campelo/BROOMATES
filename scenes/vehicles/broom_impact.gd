class_name BroomImpact
extends RefCounted
## Falha cômica do voo (Onda 3): classifica colisão/pouso e o vento de
## curva dura. Lógica pura com limiares do BroomData (.tres); Broom aplica
## (solta chapéu/barba da tripulação sentada, ejeta no pouso duro).
## Limiares pensados p/ serem alcançáveis mas evitáveis: descida total
## do Assento 2 é 3,2 m/s, então pouso duro a 2,7 m/s só acontece
## descendo de propósito no talo (ou caindo); meio stick pousa seguro.

enum Kind { NONE, HAT, BEARD, HARD_LANDING }

var _wind_time: float = 0.0
var _wind_cooldown: float = 0.0


## What a collision in flight does. peak_descent is how fast the broom was coming
## down just before, which the solver has already softened in velocity.
func collide(broom: Broom, crew: BroomCrew, velocity: Vector3, peak_descent: float) -> void:
	var impact_velocity: Vector3 = Vector3(
			velocity.x, -maxf(peak_descent, -velocity.y), velocity.z)
	if classify_collision(impact_velocity, broom.get_ground_clearance_m(),
			broom.data) == Kind.HARD_LANDING and crew.count() > 0:
		hard_landing(broom, crew, -impact_velocity.y, impact_velocity)
	else:
		broom.apply_impact_wobble(velocity.length())


## Colisão: pouso duro (descida rápida perto do chão) vence o resto;
## senão velocidade total decide chapéu (limiar baixo) e barba (alto).
func classify_collision(velocity: Vector3, clearance_m: float,
		data: BroomData) -> Kind:
	if velocity.y <= -data.hard_landing_speed \
			and clearance_m >= 0.0 and clearance_m <= 1.3:
		return Kind.HARD_LANDING
	var speed: float = velocity.length()
	if speed >= data.beard_detach_impact_speed:
		return Kind.BEARD
	if speed >= data.hat_detach_impact_speed:
		return Kind.HAT
	return Kind.NONE


## Voo duro: turbo + guinada cheia sustentados arrancam o chapéu pelo
## vento. Retorna true uma vez por rajada; soltar a curva/turbo reseta.
func update_wind(delta: float, turbo_active: bool, speed: float,
		yaw_axis: float, data: BroomData) -> bool:
	_wind_cooldown = maxf(_wind_cooldown - delta, 0.0)
	var hard_turn: bool = turbo_active and speed >= data.hat_wind_speed \
			and absf(yaw_axis) >= 0.85
	if not hard_turn:
		_wind_time = 0.0
		return false
	_wind_time += delta
	if _wind_time >= data.hat_wind_time_s and _wind_cooldown <= 0.0:
		_wind_time = 0.0
		_wind_cooldown = 2.0
		return true
	return false

## Limiares sentado: chapeu no impacto forte, barba no mais forte.
func apply_cosmetic_impact(broom: Broom, crew: BroomCrew,
		impact_speed: float) -> void:
	if impact_speed >= broom.data.hat_detach_impact_speed:
		detach_crew_cosmetic(broom, crew, &"hat")
	if impact_speed >= broom.data.beard_detach_impact_speed:
		detach_crew_cosmetic(broom, crew, &"beard")


func detach_crew_cosmetic(broom: Broom, crew: BroomCrew,
		slot: StringName) -> void:
	var detached_any: bool = false
	for occupant: Node in crew.occupants():
		if occupant.has_method(&"detach_cosmetic"):
			detached_any = bool(occupant.call(&"detach_cosmetic", slot,
				broom.linear_velocity)) or detached_any
	if detached_any:
		broom.crew_cosmetic_detached.emit(slot)


## Pouso duro: ancora na pancada, tripulacao tomba junta (ejetada p/
## os lados, chapeu/barba garantidos) e a carga derrama do cesto.
## hard_landing emite ANTES de anchor_engaged (objetivo desconta antes
## de fechar a conta). Ejecao/spill deferred: fora do flush de fisica.
func hard_landing(broom: Broom, crew: BroomCrew, descent_speed: float,
		impact_velocity: Vector3) -> void:
	var cargo: BroomCargo = broom.get_node_or_null(^"BroomCargo") as BroomCargo
	if cargo != null:
		cargo.begin_spill()
	broom.hard_landing.emit(descent_speed)
	broom.engage_anchor()
	_eject_crew_and_spill.call_deferred(broom, crew, impact_velocity)


func _eject_crew_and_spill(broom: Broom, crew: BroomCrew,
		impact_velocity: Vector3) -> void:
	var cargo: BroomCargo = broom.get_node_or_null(^"BroomCargo") as BroomCargo
	if cargo != null:
		cargo.spill_all(Vector3(impact_velocity.x, 0.0, impact_velocity.z) * 0.4)
	for occupant: Node in crew.occupants():
		var seat: Node = occupant.get_node_or_null(^"SeatController")
		if seat != null and seat.has_method(&"force_eject_tumble"):
			seat.call(&"force_eject_tumble",
				Vector3(impact_velocity.x, 3.0, impact_velocity.z) * 0.35,
				broom.data.hard_landing_tumble_s)

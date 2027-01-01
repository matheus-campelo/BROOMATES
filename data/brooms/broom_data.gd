class_name BroomData
extends Resource
## Dados de um modelo de vassoura (schema em docs/CONTRACTS.md secao 4).
## Upgrade muda performance/cesto, nunca quem pode jogar (GDD 3.2).

## How a pair flies: CLASSIC is the table of GDD 3.2, the other two are the prototype of
## docs/PROGRESS.md M2.0a.
enum Flight { CLASSIC, DIAGONAL, SPLIT }

const SEATS: CrewSeats = preload("res://data/brooms/crew_seats.tres")

@export var id: StringName = &"apprentice_broom"
@export var display_name: String = "Vassoura de Aprendiz"
@export var cost: int = 0
@export var cargo_slots: int = 2
## Velocidade maxima com turbo (m/s).
@export var max_speed: float = 10.0
## 0..1: ganho da auto-estabilizacao (aprendiz balanca muito, GDD 3.2).
@export var stability: float = 0.55
@export var wind_resistance: float = 0.3
## Times the pull and the reeling speed of the plain winch.
@export var winch_strength: float = 1.0
## Cosine of the widest angle between the winch's aim and a target it still means. The
## camera looks over the wizard's shoulder and not from its eyes, so a tight one would
## miss; a magnetic winch takes a wider one.
@export var winch_aim_cos: float = 0.94
## Deriva lenta de maos soltas (m/s, GDD 3.2), devagar o bastante para ancorar sozinha.
@export var drift_speed: float = 1.5
## With the throttle all the way and no turbo. Like max_speed this is what the engine aims
## at (m/s); the damping of the body holds the broom at 89% of it, so the slowest broom
## must aim above 5.9 to outrun a wizard who walks (5.2).
@export var cruise_speed: float = 7.0
## Custo do turbo: fracao da carga gasta por segundo (1.0 = carga cheia).
@export var turbo_drain_per_s: float = 0.2
## Recarga do turbo por segundo sem segurar o botao (dobro ancorada).
@export var turbo_regen_per_s: float = 0.25
## Apos superaquecer (carga 0), o turbo so volta ao recarregar ate aqui.
@export var turbo_recover_charge: float = 0.4
## Trade-off do turbo: fracao da guinada disponivel com turbo ativo.
@export var turbo_yaw_factor: float = 0.8
## Impacto acima desta velocidade (m/s) gera wobble comico, sem softlock.
@export var impact_wobble_speed: float = 3.0
## Velocidade vertical alvo com input total de altitude (m/s, sem carga extra).
@export var vertical_speed: float = 3.2
## Taxa de guinada do Assento 1 (graus/s, sem carga extra).
@export var yaw_rate_deg: float = 78.0
## Massa do casco sem tripulacao nem carga (kg).
@export var base_mass_kg: float = 60.0
## Massa assumida por mago embarcado (kg); entra no efeito de peso.
@export var crew_member_mass_kg: float = 70.0
## Aceleracao vertical maxima alem da gravidade, na massa de referencia (m/s2).
@export var lift_accel: float = 7.0
## Aceleracao horizontal maxima na massa de referencia (m/s2).
@export var forward_accel: float = 5.0
## Falha comica (Onda 3): colisao sentado acima disto arranca o chapeu;
## acima do limiar da barba, os dois voam (RigidBody recolhivel).
@export var hat_detach_impact_speed: float = 5.5
@export var beard_detach_impact_speed: float = 7.0
## Voo duro: turbo + guinada cheia acima desta velocidade por este
## tempo arranca o chapeu pelo vento (curva fechada tem preco).
@export var hat_wind_speed: float = 7.5
@export var hat_wind_time_s: float = 0.55
## Pouso duro: descida acima disto ao tocar o chao = tombo coletivo da
## tripulacao + carga derramada. Descida total e 3,2; meio stick e seguro.
@export var hard_landing_speed: float = 2.5
@export var hard_landing_tumble_s: float = 1.8
## The front shield stays up this long, or until something hits it.
@export var shield_time_s: float = 2.5
## Seconds from the shield going away until it can come back.
@export var shield_cooldown_s: float = 5.0
## How fast the bait leaves the hand (m/s), on top of the broom's own speed.
@export var bait_throw_speed: float = 9.0
@export var bait_life_s: float = 8.0
## Seconds between two blows of the Arcane Horn.
@export var horn_cooldown_s: float = 4.0
## A crash in flight at this speed (m/s) throws the basket's load out, unless
## somebody is out of the seat holding it.
@export var cargo_spill_speed: float = 6.0

## The look of this model: Model, its GLB, with the basket and the mounts of what every
## broom shares (docs/CONTRACTS.md section 4.2).
@export var kit: PackedScene
## What the workshop says it does.
@export_multiline var pitch: String


## The kit, ready to go on a broom or a stand. The basket is a mesh of its own, to lean.
func make_kit() -> Node3D:
	var made: Node3D = kit.instantiate() as Node3D
	var basket: Node3D = made.get_node(^"Model/Basket") as Node3D
	MeshMerge.merge(made, [basket], 0.0, MeshMerge.PROP_TRIANGLES)
	MeshMerge.merge(basket)
	return made


## The seats for a group of this size, from 1 to 4. Only the pair has other flights.
func seat_layout(group_size: int, flight: Flight = Flight.CLASSIC) -> Array[BroomSeatData]:
	match flight:
		Flight.DIAGONAL:
			return SEATS.diagonal
		Flight.SPLIT:
			return SEATS.split
	var by_size: Array[Array] = [SEATS.solo, SEATS.group_2, SEATS.group_3, SEATS.group_4]
	return by_size[clampi(group_size, 1, 4) - 1]

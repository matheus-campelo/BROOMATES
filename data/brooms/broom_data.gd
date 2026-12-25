class_name BroomData
extends Resource
## Dados de um modelo de vassoura (schema em docs/CONTRACTS.md secao 4).
## Upgrade muda performance/cesto, nunca quem pode jogar (GDD 3.2).

## How a pair flies: CLASSIC is the table of GDD 3.2, the other two are the prototype of
## docs/PROGRESS.md M2.0a.
enum Flight { CLASSIC, DIAGONAL, SPLIT }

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
## Deriva lenta sem turbo (m/s, GDD 3.2 "deriva lenta"): nao e cruzeiro
## forcado; andar de verdade e o turbo do Assento 1, parar e o freio do 2.
@export var cruise_speed: float = 1.5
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

## The one seat of the free training (GDD 3.6), which does the pair's whole job.
@export var seats_solo: Array[BroomSeatData] = []
## Layouts de assentos por tamanho de grupo (GDD 3.2, dado no .tres):
## lugares = grupo (2-4), nunca upgrade. Vazio = tabela padrao abaixo.
@export var seats_group_2: Array[BroomSeatData] = []
@export var seats_group_3: Array[BroomSeatData] = []
@export var seats_group_4: Array[BroomSeatData] = []
## The pair's seats in the other two flights: opposed diagonals and split cardinals.
@export var seats_diagonal: Array[BroomSeatData] = []
@export var seats_split: Array[BroomSeatData] = []


## Assentos p/ o grupo (clamp 1-4). Layout do .tres se completo,
## senao a tabela do GDD construida aqui (fallback de dado ausente).
func seat_layout(group_size: int, flight: Flight = Flight.CLASSIC) -> Array[BroomSeatData]:
	var size: int = clampi(group_size, 1, 4)
	var authored: Array[BroomSeatData] = seats_group_2
	if flight != Flight.CLASSIC:
		authored = seats_diagonal if flight == Flight.DIAGONAL else seats_split
	elif size == 1:
		authored = seats_solo
	elif size == 3:
		authored = seats_group_3
	elif size == 4:
		authored = seats_group_4
	if authored.size() == size:
		return authored.duplicate()
	return _default_layout(size)


func _default_layout(size: int) -> Array[BroomSeatData]:
	var layout: Array[BroomSeatData] = []
	if size == 1:
		layout.append(BroomSeatData.new(&"pilot", &"yaw_altitude",
			&"turbo_brake_winch", &"Seat1", Vector3(0.0, 0.07, -0.55)))
	elif size == 2:
		layout.append(BroomSeatData.new(&"direction", &"yaw", &"turbo",
			&"Seat1", Vector3(0.0, 0.07, -0.55)))
		layout.append(BroomSeatData.new(&"altitude", &"altitude",
			&"winch_brake", &"Seat2", Vector3(0.0, 0.07, 0.5)))
	elif size == 3:
		layout.append(BroomSeatData.new(&"direction", &"yaw", &"turbo",
			&"Seat1", Vector3(0.0, 0.07, -0.9)))
		layout.append(BroomSeatData.new(&"altitude", &"altitude",
			&"brake", &"Seat2", Vector3(0.0, 0.07, 0.0)))
		layout.append(BroomSeatData.new(&"tactical", &"none",
			&"winch_shield", &"Seat3", Vector3(0.0, 0.07, 0.9)))
	else:
		layout.append(BroomSeatData.new(&"direction", &"yaw", &"horn",
			&"Seat1", Vector3(0.0, 0.07, -1.2)))
		layout.append(BroomSeatData.new(&"propulsion", &"none",
			&"turbo_brake", &"Seat2", Vector3(0.0, 0.07, -0.4)))
		layout.append(BroomSeatData.new(&"altitude", &"altitude",
			&"shield", &"Seat3", Vector3(0.0, 0.07, 0.4)))
		layout.append(BroomSeatData.new(&"tactical", &"none",
			&"winch_bait", &"Seat4", Vector3(0.0, 0.07, 1.2)))
	return layout

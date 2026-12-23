class_name BroomData
extends Resource
## Dados de um modelo de vassoura (schema em docs/CONTRACTS.md secao 4).
## Upgrade muda performance/cesto, nunca quem pode jogar (GDD 3.2).

@export var id: StringName = &"apprentice_broom"
@export var display_name: String = "Vassoura de Aprendiz"
@export var cost: int = 0
@export var cargo_slots: int = 2
## Velocidade maxima com turbo (m/s).
@export var max_speed: float = 10.0
## 0..1: ganho da auto-estabilizacao (aprendiz balanca muito, GDD 3.2).
@export var stability: float = 0.55
@export var wind_resistance: float = 0.3
@export var winch_strength: float = 1.0
## Velocidade de cruzeiro sem turbo (m/s); a vassoura voa sempre para frente.
@export var cruise_speed: float = 4.5
## Velocidade vertical alvo com input total de altitude (m/s, sem carga extra).
@export var vertical_speed: float = 3.2
## Taxa de guinada do Assento 1 (graus/s, sem carga extra).
@export var yaw_rate_deg: float = 55.0
## Massa do casco sem tripulacao nem carga (kg).
@export var base_mass_kg: float = 60.0
## Massa assumida por mago embarcado (kg); entra no efeito de peso.
@export var crew_member_mass_kg: float = 70.0
## Aceleracao vertical maxima alem da gravidade, na massa de referencia (m/s2).
@export var lift_accel: float = 7.0
## Aceleracao horizontal maxima na massa de referencia (m/s2).
@export var forward_accel: float = 5.0

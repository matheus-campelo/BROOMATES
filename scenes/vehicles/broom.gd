class_name Broom
extends RigidBody3D
## Vassoura compartilhada do M0.3 (GDD 3.2): RigidBody3D com auto-estabilizacao,
## controles locais divididos p1_*/p2_*, efeito de peso e ancora automatica.
##
## Divisao de controles (grupo de 2, tabela do GDD 3.2):
## - Assento 1 (p1): direcao yaw/roll (A/D ou stick do gamepad 0) + Turbo (Shift/RT).
## - Assento 2 (p2): altitude (setas ou stick do gamepad 1) + freio/ancora manual
##   em p2_winch (Enter/X). O guincho do GDD entra no M1.4 (Modo Guindaste
##   proibido no M0); no M0 o verbo barato do P2 e frear/ancorar para ele nao
##   ficar morto no gate. Em M1.4 p2_winch volta a ser guincho.
## Propulsao (decisao M0.3): nao ha eixo de thrust no split, entao a vassoura
## deriva para frente em cruzeiro lento constante e o turbo acelera; o freio
## do P2 zera a velocidade alvo. Carga no M0 = massa via set_cargo() (caixas
## fisicas no cesto entram pela mesma API com o loot do M0.4/M2.6).
## Sem input de altitude a vassoura mantem a altura (hover com deriva lenta);
## sem input de direcao ela se autonivela. Ao pousar devagar, ancora sozinha;
## segurar altitude para cima solta a ancora e decola (sem botao de ancora).
##
## Arvore de nos (broom.tscn):
## Broom (RigidBody3D, grupo "broom", layer 3, mask 1/2/3/4/6/7)
## |- CollisionShape3D (BoxShape3D ao longo de Z, frente em -Z)
## |- Visual (Node3D): HandleMesh, BristlesMesh, Seat1Mesh, Seat2Mesh,
## |  BasketMesh, CargoMesh, LampMesh, AnchorMesh
## |- Seat1 (Marker3D), Seat2 (Marker3D), CargoAnchor (Marker3D)
## '- GroundRay (RayCast3D para baixo, mask layer 1)

signal anchor_engaged
signal anchor_released
signal cargo_changed(total_cargo_kg: float)

const GRAVITY: float = 9.8
const ANCHOR_MAX_SPEED: float = 1.6
const ANCHOR_SETTLE_TIME: float = 0.25
const TAKEOFF_GRACE_TIME: float = 0.9
const MAX_BANK_RAD: float = 0.38
const MAX_CARGO_TILT_RAD: float = 0.32

@export var data: BroomData

var _crew_count: int = 2
var _cargo_kg: float = 0.0
var _cargo_lateral_m: float = 0.0
var _anchored: bool = false
var _anchor_timer: float = 0.0
var _takeoff_grace: float = 0.0
var _input_override_enabled: bool = false
var _override_yaw: float = 0.0
var _override_turbo: bool = false
var _override_alt: float = 0.0
var _override_brake: bool = false
var _seats: Array[Node] = [null, null]

@onready var _ground_ray: RayCast3D = $GroundRay
@onready var _cargo_mesh: MeshInstance3D = $Visual/CargoMesh
@onready var _anchor_mesh: MeshInstance3D = $Visual/AnchorMesh
func _ready() -> void:
	if data == null:
		data = BroomData.new()
	add_to_group(&"broom")
	_ground_ray.add_exception(self)
	_apply_mass()
	_refresh_visuals()

## --- API publica (contrato em docs/CONTRACTS.md secao 4) ---
func is_anchored() -> bool:
	return _anchored
func get_cargo_kg() -> float:
	return _cargo_kg
func get_total_mass_kg() -> float:
	return data.base_mass_kg + float(_crew_count) * data.crew_member_mass_kg + _cargo_kg

## Define a carga no cesto; lateral_m > 0 = peso para a direita (entorta, GDD 3.2).
func set_cargo(kg: float, lateral_m: float = 0.0) -> void:
	_cargo_kg = maxf(kg, 0.0)
	_cargo_lateral_m = clampf(lateral_m, -1.0, 1.0)
	_apply_mass()
	_refresh_visuals()
	cargo_changed.emit(_cargo_kg)

## Tripulacao embarcada (2-4); cada mago pesa no voo. Embarque em si e do M0.4/M1.3.
func set_crew_count(count: int) -> void:
	_crew_count = clampi(count, 0, 4)
	_apply_mass()

## Ocupa o primeiro assento livre (0/1) ou -1 se lotada; atualiza a tripulacao.
func claim_seat(occupant: Node) -> int:
	for i: int in _seats.size():
		if _seats[i] == occupant:
			return i
		if _seats[i] == null:
			_seats[i] = occupant
			set_crew_count(get_crew_count())
			return i
	return -1
func release_seat(occupant: Node) -> void:
	for i: int in _seats.size():
		if _seats[i] == occupant:
			_seats[i] = null
	set_crew_count(get_crew_count())
func get_crew_count() -> int:
	var count: int = 0
	for occupant: Node in _seats:
		if occupant != null:
			count += 1
	return count
func get_seat_marker(index: int) -> Marker3D:
	return get_node_or_null("Seat%d" % (index + 1)) as Marker3D
func is_braking() -> bool:
	return _read_brake()

## Eventos/inimigos podem quebrar a ancora (GDD 3.2); esquecer botao, nao.
func break_anchor() -> void:
	if _anchored:
		_release_anchor()

## Override de input para testes automatizados (mesmos eixos de p1/p2).
func set_input_override(yaw_axis: float, turbo: bool, alt_axis: float,
		brake: bool = false) -> void:
	_input_override_enabled = true
	_override_yaw = clampf(yaw_axis, -1.0, 1.0)
	_override_turbo = turbo
	_override_alt = clampf(alt_axis, -1.0, 1.0)
	_override_brake = brake
func clear_input_override() -> void:
	_input_override_enabled = false

## --- Simulacao ---
func _physics_process(delta: float) -> void:
	_takeoff_grace = maxf(_takeoff_grace - delta, 0.0)
	var alt_axis: float = _read_alt_axis()
	if _anchored:
		if alt_axis > 0.3:
			_release_anchor()
		return
	if _read_brake() and _ground_ray.is_colliding() \
			and linear_velocity.length() < 2.5 and _takeoff_grace <= 0.0:
		_engage_anchor()
		return
	_update_anchor_detection(delta, alt_axis)
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if _anchored:
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		return
	var yaw_axis: float = _read_yaw_axis()
	var alt_axis: float = _read_alt_axis()
	var turbo: bool = _read_turbo()
	var load_factor: float = _load_factor()
	var basis_now: Basis = state.transform.basis.orthonormalized()

	_apply_linear(state, basis_now, alt_axis, turbo, load_factor)
	_apply_angular(state, basis_now, yaw_axis, turbo, load_factor)
func _apply_linear(state: PhysicsDirectBodyState3D, basis_now: Basis,
		alt_axis: float, turbo: bool, load_factor: float) -> void:
	var forward_flat: Vector3 = -basis_now.z
	forward_flat.y = 0.0
	forward_flat = forward_flat.normalized()
	var target_speed: float = data.max_speed if turbo else data.cruise_speed
	if _read_brake():
		target_speed = 0.0
	var desired: Vector3 = forward_flat * target_speed
	# Peso: carga extra reduz a subida alcancavel e a aceleracao (GDD 3.2).
	desired.y = alt_axis * data.vertical_speed * clampf(load_factor, 0.3, 1.0)
	var accel: Vector3 = (desired - state.linear_velocity) * 1.6
	var max_h: float = data.forward_accel * load_factor
	var horiz: Vector3 = Vector3(accel.x, 0.0, accel.z)
	if horiz.length() > max_h:
		horiz = horiz.normalized() * max_h
	accel.x = horiz.x
	accel.z = horiz.z
	accel.y = clampf(accel.y, -data.lift_accel, data.lift_accel * load_factor)
	# Forca = massa * (aceleracao desejada + compensacao da gravidade = hover).
	state.apply_central_force(mass * (accel + Vector3.UP * GRAVITY))
func _apply_angular(state: PhysicsDirectBodyState3D, basis_now: Basis,
		yaw_axis: float, turbo: bool, load_factor: float) -> void:
	var roll: float = atan2(basis_now.x.y, basis_now.x.x)
	var pitch: float = asin(clampf(-basis_now.z.y, -1.0, 1.0))
	# Inclina na curva (roll do Assento 1) e entorta com carga lateral.
	var cargo_tilt: float = clampf(-_cargo_kg * _cargo_lateral_m / 240.0,
			-MAX_CARGO_TILT_RAD, MAX_CARGO_TILT_RAD)
	var target_roll: float = -yaw_axis * MAX_BANK_RAD + cargo_tilt
	var target_pitch: float = -0.10 if turbo else -0.04
	var gain: float = lerpf(1.6, 4.2, clampf(data.stability, 0.0, 1.0))
	var yaw_rate: float = deg_to_rad(data.yaw_rate_deg) * sqrt(load_factor)
	var local_w: Vector3 = Vector3(
			(target_pitch - pitch) * gain,
			-yaw_axis * yaw_rate,
			(target_roll - roll) * gain)
	var desired_w: Vector3 = basis_now * local_w
	# Auto-estabilizacao assistida: converge sem espiral, mas balanca (aprendiz).
	state.angular_velocity = state.angular_velocity.lerp(desired_w, 0.35)
func _update_anchor_detection(delta: float, alt_axis: float) -> void:
	var near_ground: bool = _ground_ray.is_colliding()
	var slow: bool = linear_velocity.length() < ANCHOR_MAX_SPEED
	if near_ground and slow and alt_axis <= 0.1 and _takeoff_grace <= 0.0:
		_anchor_timer += delta
		if _anchor_timer >= ANCHOR_SETTLE_TIME:
			_engage_anchor()
	else:
		_anchor_timer = 0.0
func _engage_anchor() -> void:
	_anchored = true
	_anchor_timer = 0.0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	freeze = true
	_refresh_visuals()
	anchor_engaged.emit()
func _release_anchor() -> void:
	_anchored = false
	freeze = false
	_takeoff_grace = TAKEOFF_GRACE_TIME
	_refresh_visuals()
	anchor_released.emit()
func _load_factor() -> float:
	var reference: float = data.base_mass_kg + 2.0 * data.crew_member_mass_kg
	return clampf(reference / get_total_mass_kg(), 0.25, 1.25)
func _apply_mass() -> void:
	mass = get_total_mass_kg()
func _refresh_visuals() -> void:
	if is_node_ready():
		_cargo_mesh.visible = _cargo_kg > 0.5
		_anchor_mesh.visible = _anchored
func _read_yaw_axis() -> float:
	if _input_override_enabled:
		return _override_yaw
	return Input.get_axis(&"p1_yaw_left", &"p1_yaw_right")
func _read_alt_axis() -> float:
	if _input_override_enabled:
		return _override_alt
	return Input.get_axis(&"p2_alt_down", &"p2_alt_up")
func _read_brake() -> bool:
	if _input_override_enabled:
		return _override_brake
	return Input.is_action_pressed(&"p2_winch")
func _read_turbo() -> bool:
	if _input_override_enabled:
		return _override_turbo
	return Input.is_action_pressed(&"p1_turbo")

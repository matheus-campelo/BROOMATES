class_name Broom
extends RigidBody3D
## Vassoura compartilhada (GDD 3.2): input travado por assento amarrado
## (BroomCrew sobre layout de dados 2-4; snapshot seat_* do ocupante),
## ancora automatica, cesto real (BroomCargo), turbo com custo
## (BroomFeel), voo em BroomFlight, falha comica em BroomImpact.
## Vazia nao decola; vazia no ar desce e ancora.
signal anchor_engaged
signal anchor_released
signal cargo_changed(total_cargo_kg: float)
signal landing_state_changed(state: LandingState)
signal turbo_state_changed(charge: float, active: bool, overheated: bool)
signal impact_wobble(impact_speed: float)
signal hard_landing(impact_speed: float)
signal crew_cosmetic_detached(slot: StringName)
enum LandingState { AIRBORNE, APPROACH, READY_TO_ANCHOR, ANCHORED }
const GRAVITY: float = 9.8
const ANCHOR_MAX_SPEED: float = 1.6
const ANCHOR_SETTLE_TIME: float = 0.25
const ANCHOR_CLEARANCE_M: float = 0.9
const GROUND_RAY_LENGTH_M: float = 2.4
const TAKEOFF_GRACE_TIME: float = 0.9
const EMPTY_SINK_SPEED: float = 0.8
const MAX_BANK_RAD: float = 0.38
const MAX_CARGO_TILT_RAD: float = 0.32
@export var data: BroomData
## Tamanho do grupo = lugares (2-4, GDD 3.2); layout vem do BroomData.
@export_range(2, 4) var group_size: int = 2
var _crew_count: int = 0
var _cargo_kg: float = 0.0
var _cargo_lateral_m: float = 0.0
var _anchored: bool = false
var _anchor_timer: float = 0.0
var _takeoff_grace: float = 0.0
var _landing_state: LandingState = LandingState.AIRBORNE
var _crew: BroomCrew = BroomCrew.new()
var _feel: BroomFeel = BroomFeel.new()
var _impact: BroomImpact = BroomImpact.new()
var _flight: BroomFlight = BroomFlight.new()
var _pending_bonk: bool = false
var _last_velocity: Vector3 = Vector3.ZERO
var _pulse_time: float = 0.0
var _turbo_signal_bucket: int = -1
var _peak_descent: float = 0.0  # pico recente: solver amortece o contato
@onready var _ground_ray: RayCast3D = $GroundRay
@onready var _cargo_mesh: MeshInstance3D = $Visual/CargoMesh
@onready var _anchor_mesh: MeshInstance3D = $Visual/AnchorMesh
func _ready() -> void:
	if data == null:
		data = BroomData.new()
	_crew.configure(data.seat_layout(group_size))
	_flight.setup(self, _crew, _feel)
	add_to_group(&"broom")
	_ground_ray.add_exception(self)
	_ground_ray.target_position = Vector3(0.0, -GROUND_RAY_LENGTH_M, 0.0)
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)
	_apply_mass()
	_refresh_visuals()
func is_anchored() -> bool: return _anchored
func get_cargo_kg() -> float: return _cargo_kg
func get_cargo_lateral_m() -> float: return _cargo_lateral_m
func get_cargo_score() -> int:
	var cargo: BroomCargo = get_node_or_null(^"BroomCargo") as BroomCargo
	return cargo.get_score() if cargo != null else 0
func get_cargo_count() -> int:
	var cargo: BroomCargo = get_node_or_null(^"BroomCargo") as BroomCargo
	return cargo.get_count() if cargo != null else 0
func get_cargo_tilt_rad() -> float:
	return clampf(-_cargo_kg * _cargo_lateral_m / 240.0,
			-MAX_CARGO_TILT_RAD, MAX_CARGO_TILT_RAD)
func get_total_mass_kg() -> float:
	return data.base_mass_kg + float(_crew_count) * data.crew_member_mass_kg + _cargo_kg
func get_landing_state() -> LandingState: return _landing_state
func is_landing_ready() -> bool: return _landing_state == LandingState.READY_TO_ANCHOR
func get_anchor_progress() -> float:
	return 1.0 if _anchored else clampf(_anchor_timer / ANCHOR_SETTLE_TIME, 0.0, 1.0)
func get_ground_clearance_m() -> float:
	if not _ground_ray.is_colliding():
		return -1.0
	return _ground_ray.global_position.distance_to(_ground_ray.get_collision_point())
func get_turbo_charge() -> float: return _feel.turbo_charge
func is_turbo_active() -> bool: return _feel.turbo_active
func is_turbo_overheated() -> bool: return _feel.turbo_overheated
func is_wobbling() -> bool: return _feel.is_wobbling()
func is_braking() -> bool: return _crew.read_brake()
func is_seat_occupied(index: int) -> bool: return _crew.is_occupied(index)
func get_crew_count() -> int: return _crew.count()
func get_seat_count() -> int: return _crew.seat_count()
func has_free_seat() -> bool: return _crew.has_free_seat()
func get_seat_definition(index: int) -> BroomSeatData:
	return _crew.definition(index)
## Muda o tamanho do grupo (lobby): layout novo do BroomData. So com a
## vassoura vazia — trocar lugar com gente sentada e do M1 (swap).
func set_group_size(size: int) -> bool:
	if get_crew_count() > 0:
		return false
	group_size = clampi(size, 2, 4)
	_crew.configure(data.seat_layout(group_size))
	_flight.setup(self, _crew, _feel)
	return true
func get_propulsion_state() -> StringName:
	if _anchored:
		return &"anchored"
	if get_crew_count() == 0:
		return &"empty_sink"
	if _crew.read_brake():
		return &"braking"
	return &"turbo" if _feel.turbo_active else &"drift"
## Carga no cesto; lateral_m > 0 = peso para a direita (entorta, GDD 3.2).
func set_cargo(kg: float, lateral_m: float = 0.0) -> void:
	_cargo_kg = maxf(kg, 0.0)
	_cargo_lateral_m = clampf(lateral_m, -1.0, 1.0)
	_apply_mass()
	_refresh_visuals()
	cargo_changed.emit(_cargo_kg)
## Massa da tripulacao (0-4). NAO libera input: input e por assento ocupado.
func set_crew_count(count: int) -> void:
	_crew_count = clampi(count, 0, 4)
	_apply_mass()
func claim_seat(occupant: Node, preferred: int = -1) -> int:
	var index: int = _crew.claim(occupant, preferred)
	if index >= 0: set_crew_count(get_crew_count())
	return index
func release_seat(occupant: Node) -> void:
	_crew.release(occupant)
	set_crew_count(get_crew_count())
func get_seat_marker(index: int) -> Marker3D:
	var definition: BroomSeatData = _crew.definition(index)
	if definition == null:
		return null
	var marker: Marker3D = get_node_or_null(
		NodePath(definition.marker_name)) as Marker3D
	if marker == null:
		# Seat3/Seat4 sem mesh no M0: marcador nasce do dado (offset).
		marker = Marker3D.new()
		marker.name = definition.marker_name
		marker.position = definition.local_offset
		add_child(marker)
	return marker
## Eventos/inimigos podem quebrar a ancora (GDD 3.2); esquecer botao, nao.
func break_anchor() -> void:
	if _anchored: _release_anchor()
## Bonk comico externo (armadilha/evento); colisao fisica usa o mesmo caminho.
func apply_impact_wobble(impact_speed: float) -> bool:
	if _anchored or not _feel.trigger_wobble(impact_speed, data):
		return false
	_pending_bonk = true
	impact_wobble.emit(impact_speed)
	_impact.apply_cosmetic_impact(self, _crew, impact_speed)
	return true
## Override de input p/ testes (mesmos eixos, mesma trava por assento).
func set_input_override(yaw: float, turbo: bool, alt: float, brake: bool = false) -> void:
	_crew.set_input_override(yaw, turbo, alt, brake)
func clear_input_override() -> void: _crew.clear_input_override()
func _physics_process(delta: float) -> void:
	_crew.refresh_inputs(delta)
	_takeoff_grace = maxf(_takeoff_grace - delta, 0.0)
	_pulse_time += delta
	_feel.update_wobble(delta)
	_update_turbo(delta)
	if not _anchored and _impact.update_wind(delta, _feel.turbo_active,
			linear_velocity.length(), _crew.read_yaw_axis(), data):
		_impact.detach_crew_cosmetic(self, _crew, &"hat")  # curva dura: chapeu voa
	var alt_axis: float = _crew.read_alt_axis()
	if _anchored:  # decolagem exige Assento 2 pedindo subida: vazia nao sai
		if alt_axis > 0.3 and get_crew_count() > 0: _release_anchor()
	else:
		var clearance: float = get_ground_clearance_m()
		if _crew.read_brake() and clearance >= 0.0 and clearance <= ANCHOR_CLEARANCE_M \
				and linear_velocity.length() < 2.5 and _takeoff_grace <= 0.0:
			engage_anchor()
		else:
			_update_anchor_detection(delta, alt_axis, clearance)
	_update_landing_state(alt_axis)
	_refresh_visuals()
	_peak_descent = maxf(_peak_descent * exp(-delta * 4.0), -linear_velocity.y)
	_last_velocity = linear_velocity
func _update_turbo(delta: float) -> void:
	var requested: bool = _crew.read_turbo_requested() and not _anchored
	_feel.update_turbo(delta, requested, data, 2.0 if _anchored else 1.0)
	var bucket: int = int(_feel.turbo_charge * 20.0) \
			+ (100 if _feel.turbo_active else 0) + (200 if _feel.turbo_overheated else 0)
	if bucket != _turbo_signal_bucket:
		_turbo_signal_bucket = bucket
		turbo_state_changed.emit(_feel.turbo_charge, _feel.turbo_active, _feel.turbo_overheated)
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if _anchored:
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		return
	if _pending_bonk:
		_pending_bonk = false
		state.linear_velocity.x *= 0.55
		state.linear_velocity.z *= 0.55
	var load_factor: float = _flight.load_factor()
	var basis_now: Basis = state.transform.basis.orthonormalized()
	_flight.apply_linear(state, basis_now, _crew.read_alt_axis(), load_factor)
	_flight.apply_angular(state, basis_now, _crew.read_yaw_axis(), load_factor)
func _update_anchor_detection(delta: float, alt_axis: float, clearance: float) -> void:
	if _anchor_conditions_met(alt_axis, clearance):
		_anchor_timer += delta
		if _anchor_timer >= ANCHOR_SETTLE_TIME: engage_anchor()
	else: _anchor_timer = 0.0
func _anchor_conditions_met(alt_axis: float, clearance: float) -> bool:
	return clearance >= 0.0 and clearance <= ANCHOR_CLEARANCE_M \
			and linear_velocity.length() < ANCHOR_MAX_SPEED \
			and alt_axis <= 0.1 and _takeoff_grace <= 0.0
func _update_landing_state(alt_axis: float) -> void:
	var clearance: float = get_ground_clearance_m()
	var next: LandingState = LandingState.AIRBORNE
	if _anchored:
		next = LandingState.ANCHORED
	elif _anchor_conditions_met(alt_axis, clearance):
		next = LandingState.READY_TO_ANCHOR
	elif clearance >= 0.0:
		next = LandingState.APPROACH
	if next != _landing_state:
		_landing_state = next
		landing_state_changed.emit(_landing_state)
func engage_anchor() -> void:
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
func _on_body_entered(_body: Node) -> void:
	if _anchored or _takeoff_grace > 0.0: return
	var impact_velocity: Vector3 = Vector3(_last_velocity.x, -maxf(_peak_descent, -_last_velocity.y), _last_velocity.z)
	var kind: BroomImpact.Kind = _impact.classify_collision(
		impact_velocity, get_ground_clearance_m(), data)
	if kind == BroomImpact.Kind.HARD_LANDING and get_crew_count() > 0:
		_impact.hard_landing(self, _crew, -impact_velocity.y, impact_velocity)
	else: apply_impact_wobble(_last_velocity.length())
func _apply_mass() -> void: mass = get_total_mass_kg()
func _refresh_visuals() -> void:
	if not is_node_ready(): return
	_cargo_mesh.visible = _cargo_kg > 0.5
	_anchor_mesh.visible = _anchored or is_landing_ready()
	var pulse: float = 1.15 + 0.2 * sin(_pulse_time * 6.0) if is_landing_ready() else 1.0
	_anchor_mesh.scale = Vector3.ONE * pulse

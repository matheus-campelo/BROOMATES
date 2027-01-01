class_name Broom
extends RigidBody3D
## Vassoura compartilhada (GDD 3.2): input travado por assento amarrado
## (BroomCrew sobre layout de dados 1-4), ancora automatica, cesto real
## (BroomCargo), turbo com custo (BroomFeel), voo em BroomFlight, falha
## comica em BroomImpact. Vazia nao decola; vazia no ar desce e ancora.
signal anchor_engaged
signal anchor_released
signal cargo_changed(total_cargo_kg: float)
signal landing_state_changed(state: LandingState)
signal turbo_state_changed(charge: float, active: bool, overheated: bool)
signal impact_wobble(impact_speed: float)
signal hard_landing(impact_speed: float)
signal crew_cosmetic_detached(slot: StringName)
## Somebody sat down, left or changed seats.
signal crew_changed
enum LandingState { AIRBORNE, APPROACH, READY_TO_ANCHOR, ANCHORED }
const GRAVITY: float = 9.8
const GROUND_RAY_LENGTH_M: float = 2.4
@export var data: BroomData
## Tamanho do grupo = lugares (2-4, GDD 3.2; 1 no Treino Livre, 3.6); layout vem do BroomData.
@export_range(1, 4) var group_size: int = 2
var flight: BroomData.Flight = BroomData.Flight.CLASSIC
var allow_solo_flights: bool = false
var _crew_count: int = 0
var _cargo_kg: float = 0.0
var _cargo_lateral_m: float = 0.0
var _anchored: bool = false
var _landing: BroomLanding = BroomLanding.new()
var _landing_state: LandingState = LandingState.AIRBORNE
var _crew: BroomCrew = BroomCrew.new()
var _feel: BroomFeel = BroomFeel.new()
var _impact: BroomImpact = BroomImpact.new()
var _flight: BroomFlight = BroomFlight.new()
var _pending_bonk: bool = false
var _last_velocity: Vector3 = Vector3.ZERO
var _turbo_signal_bucket: int = -1
var _peak_descent: float = 0.0  # pico recente: solver amortece o contato
@onready var _ground_ray: RayCast3D = $GroundRay
@onready var _look: BroomLook = $Visual
@onready var _shield: BroomShield = $BroomShield
@onready var _cargo: BroomCargo = $BroomCargo
@onready var _winch: Winch = $Winch
@onready var _crane: BroomCrane = $BroomCrane
@onready var _horn: ArcaneHorn = $ArcaneHorn
func _ready() -> void:
	_crew.configure(data.seat_layout(group_size))
	BroomCrew.place_seats(self)
	_flight.setup(self, _crew, _feel)
	add_to_group(&"broom")
	_ground_ray.add_exception(self)
	_ground_ray.target_position = Vector3(0.0, -GROUND_RAY_LENGTH_M, 0.0)
	anchor_engaged.connect(BroomCrew.block_carried_items.bind(self))
	anchor_released.connect(BroomCrew.block_carried_items.bind(self))
	crew_changed.connect(BroomCrew.block_carried_items.bind(self))  # the layout may have changed
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)
	wear(data)
## Turns into another model; whoever and whatever is aboard stays there.
func wear(model: BroomData) -> void:
	data = model
	_look.wear(model)
	_cargo.settle()
	_apply_mass()
func is_anchored() -> bool: return _anchored
func get_cargo_kg() -> float: return _cargo_kg
func get_cargo_lateral_m() -> float: return _cargo_lateral_m
func get_cargo_score() -> int: return _cargo.get_score()
func get_cargo_count() -> int: return _cargo.get_count()
func get_cargo_tilt_rad() -> float: return _flight.cargo_tilt_rad()
func get_throttle() -> float: return _crew.read_throttle(get_ground_clearance_m() < 0.0)
func get_total_mass_kg() -> float:
	return data.base_mass_kg + float(_crew_count) * data.crew_member_mass_kg + _cargo_kg
func get_landing_state() -> LandingState: return _landing_state
func is_landing_ready() -> bool: return _landing_state == LandingState.READY_TO_ANCHOR
func get_anchor_progress() -> float:
	return 1.0 if _anchored else _landing.progress()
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
func get_crew() -> BroomCrew: return _crew
func get_shield() -> BroomShield: return _shield
func get_cargo() -> BroomCargo: return _cargo
func get_winch() -> Winch: return _winch
func get_crane() -> BroomCrane: return _crane
func get_horn() -> ArcaneHorn: return _horn
func get_look() -> BroomLook: return _look
## Muda o tamanho do grupo (lobby); so dupla troca voo salvo allow_solo_flights.
func set_group_size(size: int, how: BroomData.Flight = flight) -> bool:
	if _crew.occupants().size() > (size if _anchored else 0):
		return false
	group_size = clampi(size, 1, 4)
	var can_switch: bool = group_size == 2 or (allow_solo_flights and group_size == 1)
	flight = how if can_switch else BroomData.Flight.CLASSIC
	_crew.configure(data.seat_layout(group_size, flight))
	BroomCrew.place_seats(self)
	_seat_crew()
	return true
func get_propulsion_state() -> StringName:
	if _anchored:
		return &"anchored"
	if get_crew_count() == 0:
		return &"empty_sink"
	if _crew.read_brake():
		return &"braking"
	if _feel.turbo_active:
		return &"turbo"
	return &"cruise" if get_throttle() > 0.0 else &"drift"
## Carga no cesto; lateral_m > 0 = peso para a direita (entorta, GDD 3.2).
func set_cargo(kg: float, lateral_m: float = 0.0) -> void:
	_cargo_kg = maxf(kg, 0.0)
	_cargo_lateral_m = clampf(lateral_m, -1.0, 1.0)
	_look.load_tilt_rad = get_cargo_tilt_rad()
	_apply_mass()
	cargo_changed.emit(_cargo_kg)
## Massa da tripulacao (0-4). NAO libera input: input e por assento ocupado.
func set_crew_count(count: int) -> void:
	_crew_count = clampi(count, 0, 4)
	_apply_mass()
func claim_seat(occupant: Node, preferred: int = -1) -> int:
	var index: int = _crew.claim(occupant, preferred)
	if index >= 0: _seat_crew()
	return index
func release_seat(occupant: Node) -> void:
	_crew.release(occupant)
	_seat_crew()
func swap_seats(first: int, second: int) -> void:
	_crew.swap(first, second)
	_seat_crew()
## Who sits in each seat, as a guest hears it from the host; null is nobody.
func set_crew(occupants: Array[Node]) -> void:
	_crew.replace(occupants)
	_seat_crew()
## The crew list is the truth, and each wizard's seat controller follows it.
func _seat_crew() -> void:
	set_crew_count(_crew.occupants().size())
	for occupant: Node in _crew.occupants():
		var seat: SeatController = SeatController.of(occupant)
		if seat != null: seat.sit(self, _crew.seat_of(occupant))
	crew_changed.emit()
func get_seat_marker(index: int) -> Marker3D:
	var definition: BroomSeatData = _crew.definition(index)
	return get_node(NodePath(definition.marker_name)) as Marker3D if definition != null else null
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
func set_input_override(yaw: float, turbo: bool, alt: float, brake: bool = false,
		throttle: float = 0.0) -> void:
	_crew.get_hands().hold({&"yaw": yaw, &"turbo": float(turbo), &"altitude": alt,
			&"brake": float(brake), &"throttle": throttle})
func clear_input_override() -> void: _crew.get_hands().let_go()
func _physics_process(delta: float) -> void:
	_crew.refresh_inputs(delta)
	_feel.update_wobble(delta)
	_update_turbo(delta)
	if not _anchored and _impact.update_wind(delta, _feel.turbo_active,
			linear_velocity.length(), _crew.read_yaw_axis(), data):
		_impact.detach_crew_cosmetic(self, _crew, &"hat")  # curva dura: chapeu voa
	var alt_axis: float = _crew.read_alt_axis()
	if _anchored:  # decolagem exige Assento 2 pedindo subida: vazia nao sai
		if alt_axis > 0.3 and get_crew_count() > 0: _release_anchor()
	elif _landing.should_anchor(delta, self, alt_axis) and not _crane.is_on():
		engage_anchor()
	_update_landing_state(alt_axis)
	_peak_descent = maxf(_peak_descent * exp(-delta * 4.0), -linear_velocity.y)
	_last_velocity = linear_velocity
func _update_turbo(delta: float) -> void:
	var requested: bool = _crew.read_turbo_requested() and not (_anchored or _crane.is_on())
	_feel.update_turbo(delta, requested, data, 2.0 if _anchored else 1.0)
	_announce_turbo()
func _announce_turbo() -> void:
	var bucket: int = int(_feel.turbo_charge * 20.0) \
			+ (100 if _feel.turbo_active else 0) + (200 if _feel.turbo_overheated else 0)
	if bucket != _turbo_signal_bucket:
		_turbo_signal_bucket = bucket
		turbo_state_changed.emit(_feel.turbo_charge, _feel.turbo_active, _feel.turbo_overheated)
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if freeze: return  # anchored, or a guest's copy that BodyMirror moves
	if _pending_bonk:
		_pending_bonk = false
		state.linear_velocity.x *= 0.55
		state.linear_velocity.z *= 0.55
	var load_factor: float = _flight.load_factor()
	var basis_now: Basis = state.transform.basis.orthonormalized()
	_flight.apply_linear(state, basis_now, _crew.read_alt_axis(), load_factor)
	_flight.apply_angular(state, basis_now, _crew.read_yaw_axis(), load_factor)
func _update_landing_state(alt_axis: float) -> void:
	var clearance: float = get_ground_clearance_m()
	var next: LandingState = LandingState.AIRBORNE
	if _anchored:
		next = LandingState.ANCHORED
	elif _landing.is_ready(linear_velocity.length(), alt_axis, clearance):
		next = LandingState.READY_TO_ANCHOR
	elif clearance >= 0.0:
		next = LandingState.APPROACH
	_set_landing_state(next)
func _set_landing_state(next: LandingState) -> void:
	if next != _landing_state:
		_landing_state = next
		landing_state_changed.emit(_landing_state)
	_look.anchor_wanted = get_anchor_progress() if _anchored or is_landing_ready() else 0.0
func engage_anchor() -> void:
	_anchored = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	freeze = true
	anchor_engaged.emit()
func _release_anchor() -> void:
	_anchored = false
	freeze = false
	_landing.take_off()
	anchor_released.emit()
## On a guest's computer the host flies this broom and says how it is.
func show_state(landing: LandingState, charge: float, active: bool, overheated: bool) -> void:
	var was_anchored: bool = _anchored
	_anchored = landing == LandingState.ANCHORED
	if _anchored != was_anchored: (anchor_engaged if _anchored else anchor_released).emit()
	_set_landing_state(landing)
	_feel.turbo_charge = charge
	_feel.turbo_active = active
	_feel.turbo_overheated = overheated
	_announce_turbo()
func _on_body_entered(body: Node) -> void:
	if _anchored or _landing.is_taking_off() or body == _winch.get_load() \
			or _shield.absorb(_last_velocity): return
	_impact.collide(self, _crew, _last_velocity, _peak_descent)
func _apply_mass() -> void: mass = get_total_mass_kg()

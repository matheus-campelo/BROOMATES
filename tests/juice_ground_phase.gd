class_name JuiceGroundPhase
extends RefCounted
## The part of juice_integration_check about dust, sparks and stars, in the real arena.
## Intent: docs/PROGRESS.md M2.7c "poeira em corrida/pouso/tombo, faiscas em impacto
## fragil >4 m/s e estrelas no tombo disparam pelos eventos existentes" and
## docs/ART_DIRECTION.md 4 "estrelas comicas girando sobre a cabeca no tombo".

signal asserted(condition: bool, label: String)

## Clear floor by the north wall of the arena.
const BY_THE_WALL: Vector3 = Vector3(12.0, 0.05, -17.6)
const WALL_Z: float = -20.0
## TestLightBox is a cube of 0.65 m.
const CRATE_HALF_M: float = 0.325

var _flight: JuiceFlightPhase
var _wizard: WizardPlayer
var _crate: RigidBody3D
var _vfx: VfxDirector


func play(world: Node3D, wizard: WizardPlayer, flight: JuiceFlightPhase) -> void:
	_flight = flight
	_wizard = wizard
	_crate = world.get_node(^"TestLightBox") as RigidBody3D
	_vfx = world.get_node(^"VfxDirector") as VfxDirector
	await _only_running_kicks_dust()
	await _landing_and_falling_raise_dust()
	await _a_crate_sparks_where_it_hits()
	await _only_a_hit_above_four_sparks()
	await _one_that_lies_still_sparks_when_hit()
	await _a_crate_put_somewhere_does_not()
	await _the_stars_find_the_head()


func _only_running_kicks_dust() -> void:
	_flight.teleport(_wizard, Vector3(4.0, 0.05, -16.0))
	await _flight.frames(20)
	var trail: GPUParticles3D = _wizard.get_node(^"DustPuff/RunTrail") as GPUParticles3D
	Input.action_press(&"move_right")
	await _flight.frames(40)
	_assert(not trail.emitting, "walking raises no dust")
	Input.action_press(&"sprint")
	await _flight.frames(30)
	var kicked: Vector3 = trail.global_basis.z
	_assert(trail.emitting and kicked.dot(_wizard.velocity.normalized()) < -0.9,
			"running does, kicked back (%s at %s)" % [kicked, _wizard.velocity])
	Input.action_release(&"move_right")
	Input.action_release(&"sprint")
	await _flight.frames(40)
	_assert(not trail.emitting, "and it stops with the wizard")


func _landing_and_falling_raise_dust() -> void:
	var falls: Callable = _flight.teleport.bind(_wizard, BY_THE_WALL + Vector3.UP * 2.0)
	_assert((await _places_of(DustPuff, 60, falls)).size() == 1, "landing raises dust")


func _a_crate_sparks_where_it_hits() -> void:
	_flight.teleport(_wizard, BY_THE_WALL)
	(_wizard.get_node(^"VisualRoot") as Node3D).rotation.y = 0.0
	await _flight.frames(20)
	var thrown: Array[Vector3] = await _hits_after(Vector3(0.0, 1.5, -9.0))
	_assert(not thrown.is_empty() and thrown.all(func(at: Vector3) -> bool: return at.z < WALL_Z + 0.8),
			"a crate thrown at the wall sparks there, and not in the hands (%s)" % [thrown])
	_assert((await _hits_after(Vector3(0.0, 1.0, -1.0))).is_empty(), "one put down gently does not spark")


func _only_a_hit_above_four_sparks() -> void:
	for fall: Array in [[0.55, 0], [1.3, 1]]:
		_crate.global_position = BY_THE_WALL + Vector3(0.0, CRATE_HALF_M + float(fall[0]), 2.0)
		_crate.global_rotation = Vector3.ZERO
		_crate.angular_velocity = Vector3.ZERO
		var drops: Callable = _crate.set_linear_velocity.bind(Vector3.ZERO)
		_assert((await _places_of(FragileImpact, 45, drops)).size() == int(fall[1]),
				"a fall of %.2f m, %.1f m/s, sparks %d times" % [fall[0], sqrt(19.6 * float(fall[0])), fall[1]])


func _one_that_lies_still_sparks_when_hit() -> void:
	var heavy: RigidBody3D = _crate.get_node(^"../TestHeavyCrate") as RigidBody3D
	var lies_at: Vector3 = _crate.global_position
	heavy.global_position = lies_at + Vector3(-2.0, 0.3, 0.0)
	heavy.global_rotation = Vector3.ZERO
	var rams: Callable = heavy.set_linear_velocity.bind(Vector3(9.0, 0.0, 0.0))
	var hits: Array[Vector3] = await _places_of(FragileImpact, 20, rams)
	_assert(hits.any(func(at: Vector3) -> bool: return at.distance_to(lies_at) < 1.0),
			"and so does one that lies still when another rams it (%s)" % [hits])


## Where the crate sparks once the hands, a metre from the body and 1.3 m from the
## wall, let go of it that fast.
func _hits_after(velocity: Vector3) -> Array[Vector3]:
	var hands: CarryHands = CarryHands.of(_wizard)
	_crate.global_position = BY_THE_WALL + Vector3(0.0, 1.2, -1.1)
	hands.grab_body(_crate)
	await _flight.frames(20)
	return await _places_of(FragileImpact, 40, hands.release_held.bind(velocity))


func _a_crate_put_somewhere_does_not() -> void:
	_crate.global_position = Vector3(12.0, 9.0, -14.0)
	_crate.linear_velocity = Vector3(0.0, -12.0, 0.0)
	# Past the ticks after one hit in which FragileHits tells no other.
	await _flight.frames(FragileHits.QUIET_TICKS + 4)
	var arena: GreyboxArena = _vfx.get_node(^"../GreyboxArena") as GreyboxArena
	_assert((await _places_of(FragileImpact, 10, arena.queue_return.bind(_crate))).is_empty(),
			"one the arena brings back in mid fall does not spark")


func _the_stars_find_the_head() -> void:
	_flight.teleport(_wizard, BY_THE_WALL)
	await _flight.frames(20)
	var tumbles: Callable = _wizard.trigger_tumble.bind(Vector3(2.0, 0.0, 2.0), 1.6, true)
	_assert(not (await _places_of(DustPuff, 50, tumbles)).is_empty(), "a tumble raises dust")
	var visual: WizardVisual = _wizard.get_node(^"VisualRoot") as WizardVisual
	var head: Vector3 = visual.get_cosmetic_spawn_position(WizardVisual.SLOT_HAT)
	var stars: Array[Node] = _wizard.get_node(^"TumbleStars").get_children()
	var middle: Vector3 = Vector3.ZERO
	for star: Node3D in stars:
		middle += star.global_position / float(stars.size())
	_assert(head.y < 0.8 and Vector2(middle.x - head.x, middle.z - head.z).length() < 0.15
			and middle.y > head.y and middle.y < head.y + 0.7,
			"the stars circle over the head of who lies down (head at %s, stars at %s)" % [head, middle])


## Where the director starts effects of that kind in that many ticks after the act.
func _places_of(kind: Script, ticks: int, act: Callable) -> Array[Vector3]:
	var places: Array[Vector3] = []
	var note: Callable = func(effect: Node3D) -> void:
		if is_instance_of(effect, kind):
			# The director puts it in its place right after adding it.
			(func() -> void: places.append(effect.global_position)).call_deferred()
	_vfx.child_entered_tree.connect(note)
	act.call()
	await _flight.frames(ticks)
	_vfx.child_entered_tree.disconnect(note)
	return places


func _assert(condition: bool, label: String) -> void:
	asserted.emit(condition, label)

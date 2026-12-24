class_name AudioBinder
extends RefCounted
## Fiacao de sinais do AudioDirector (extraido pelo teto de linhas):
## liga magos/maos/assentos/vassoura/arena aos SFX, duck-typed e
## idempotente (claim por kind+instance_id). Nao toca som nem guarda
## estado de mix: so traduz sinal de gameplay -> play_at/play_ui do
## diretor. Turbo da vassoura: sinal so diz ligado/desligado e calor;
## o amount continua vindo da velocidade no AudioDirector._process.

var _director: AudioDirector = null
var _bound: Dictionary = {}


func _init(director: AudioDirector) -> void:
	_director = director


## Liga P1+P2 (mago+maos+assento) + vassoura + arena do game_world.
## Retorna quantos binds foram tentados (idempotente: repetir nao
## duplica conexoes nem magos, mas conta o mesmo total).
func bind_world(world: Node) -> int:
	var binds: int = 0
	for wizard_name: StringName in [&"WizardPlayer", &"WizardPlayerP2"]:
		var wizard: CharacterBody3D = world.get_node_or_null(
				NodePath(wizard_name)) as CharacterBody3D
		if wizard == null:
			continue
		bind_wizard(wizard)
		binds += 1
		var hands: Node = wizard.get_node_or_null(^"HandsController")
		if hands != null:
			bind_hands(hands, wizard)
			binds += 1
		var seat: Node = wizard.get_node_or_null(^"SeatController")
		if seat != null:
			bind_seat(seat, wizard)
			binds += 1
	var broom: RigidBody3D = world.get_node_or_null(^"Broom") as RigidBody3D
	if broom != null:
		bind_broom(broom)
		binds += 1
	var arena: Node = world.get_node_or_null(^"GreyboxArena")
	if arena != null:
		bind_arena(arena)
		binds += 1
	return binds


func bind_wizard(wizard: CharacterBody3D) -> void:
	if wizard == null or not _claim(&"wizard", wizard):
		return
	_director.register_wizard(wizard)
	_connect(wizard, &"tumble_started",
			func(_d: float, _dir: Vector3) -> void:
				_director.play_at(&"tumble", wizard.global_position, 1.0)
				_director.play_at(&"effort_grunt", wizard.global_position, 0.8))
	_connect(wizard, &"cosmetic_detached",
			func(slot: StringName, prop: Node3D) -> void:
				_director.play_at(
						&"hat_detach" if slot == &"hat" else &"beard_detach",
						prop.global_position, 1.0))
	_connect(wizard, &"tumble_ended",
			func() -> void:
				_director.play_at(&"land", wizard.global_position, 0.45, 1.1))


func bind_hands(hands: Node, owner: Node3D) -> void:
	if hands == null or not _claim(&"hands", hands):
		return
	_connect(hands, &"item_grabbed",
			func(body: RigidBody3D, weight: int) -> void:
				_director.play_at(&"grab", body.global_position,
						0.8 + 0.35 * float(weight))
				_director.play_at(
						&"effort_grunt" if weight >= 2 else &"effort_light",
						owner.global_position, 0.9 if weight >= 2 else 0.5))
	_connect(hands, &"item_released",
			func(body: RigidBody3D) -> void:
				var speed: float = body.linear_velocity.length()
				if speed > 3.0:
					_director.play_at(&"throw", owner.global_position,
							clampf(speed / 12.0, 0.5, 1.3))
					_director.play_at(&"effort_light", owner.global_position, 0.7)
				else:
					_director.play_at(&"grab", body.global_position, 0.5, 0.8))
	_connect(hands, &"cosmetic_reattached",
			func(_slot: StringName) -> void:
				_director.play_at(&"grab", owner.global_position, 0.9, 1.35))


## The clicks are only for whoever plays on this computer; the rest is heard there.
func bind_seat(seat: Node, owner: Node3D) -> void:
	if seat == null or not _claim(&"seat", seat):
		return
	var is_ours: bool = not owner is RemoteWizard
	_connect(seat, &"boarded",
			func(_index: int) -> void:
				_director.play_at(&"board", owner.global_position, 1.0)
				if is_ours: _director.play_ui(&"ui_confirm", 0.7))
	_connect(seat, &"disembarked",
			func() -> void:
				_director.play_at(&"disembark", owner.global_position, 1.0)
				if is_ours: _director.play_ui(&"ui_click", 0.7))
	_connect(seat, &"seat_changed",
			func(_index: int) -> void:
				_director.play_at(&"seat_swap", owner.global_position, 1.0))
	_connect(seat, &"settled",
			func() -> void:
				_director.play_at(&"board", owner.global_position, 0.8, 1.25))
	for denied: StringName in [&"board_denied", &"disembark_denied"]:
		_connect(seat, denied,
				func(_reason: StringName) -> void:
					_director.play_ui(&"ui_denied", 0.9))


func bind_broom(broom: RigidBody3D) -> void:
	if broom == null or not _claim(&"broom", broom):
		return
	_director.register_broom(broom)
	_connect(broom, &"anchor_engaged",
			func() -> void:
				_director.play_at(&"anchor", broom.global_position, 1.0))
	_connect(broom, &"anchor_released",
			func() -> void:
				_director.play_at(&"anchor_release", broom.global_position, 1.0))
	# Carga ignorada: amount vem da velocidade no _process do diretor.
	_connect(broom, &"turbo_state_changed",
			func(_charge: float, active: bool, hot: bool) -> void:
				_director.on_broom_turbo_signal(active, hot))
	var shield: Node = broom.get_node_or_null(^"BroomShield")
	if shield == null:
		return
	_connect(shield, &"raised",
			func() -> void:
				_director.play_at(&"shield_up", broom.global_position, 1.0))
	_connect(shield, &"blocked",
			func(speed: float) -> void:
				_director.play_at(&"shield_hit", broom.global_position,
						clampf(speed / 6.0, 0.7, 1.3)))
	_bind_tools(broom as Broom)


func _bind_tools(broom: Broom) -> void:
	var winch: Winch = broom.get_winch()
	winch.fired.connect(func() -> void:
		_director.play_at(&"winch_fire", winch.get_muzzle_position(), 1.0))
	winch.caught.connect(func() -> void:
		_director.play_at(&"winch_catch", winch.get_hook_position(), 1.0))
	winch.let_go.connect(func() -> void:
		_director.play_at(&"anchor_release", winch.get_hook_position(), 0.9, 1.35))
	broom.get_crane().locked.connect(func() -> void:
		_director.play_at(&"crane_lock", broom.global_position, 1.0))
	broom.get_crane().freed.connect(func() -> void:
		_director.play_at(&"crane_lock", broom.global_position, 0.7, 0.75))
	broom.get_horn().blown.connect(func() -> void:
		_director.play_at(&"arcane_horn", broom.global_position, 1.3))
	broom.get_cargo().cargo_slid.connect(func(held: bool) -> void:
		_director.play_at(&"effort_grunt" if held else &"tumble",
				broom.global_position, 1.0))


func bind_arena(arena: Node) -> void:
	if arena == null or not _claim(&"arena", arena):
		return
	_connect(arena, &"ring_passed",
			func(_index: int, body: Node3D) -> void:
				_director.play_at(&"ring_success", body.global_position, 1.0))
	_connect(arena, &"body_returned",
			func(_body: Node3D, at: Vector3) -> void:
				_director.play_at(&"abyss_return", at, 1.0))


func _claim(kind: StringName, node: Node) -> bool:
	var key: String = "%s:%d" % [kind, node.get_instance_id()]
	if _bound.has(key):
		return false
	_bound[key] = true
	return true


func _connect(source: Node, signal_name: StringName,
		handler: Callable) -> void:
	if source.has_signal(signal_name):
		source.connect(signal_name, handler)

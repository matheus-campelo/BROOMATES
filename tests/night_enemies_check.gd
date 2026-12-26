extends EnemyGamesCheck
## Two players and the enemies that the night itself puts on the island: both games show the
## same ones, a pigeon steals from the guest and the inspector stamps the guest. What the
## mannequin does is in mannequin_check.
## Intent: docs/GDD.md 5.1 (what the two of them do, and how to get a hat back out of the
## nest), 8 ("host simula [...] acessórios soltos, inimigos") and docs/PROGRESS.md M3.7 and M3.8.
## Run: godot --headless --path . --script res://tests/night_enemies_check.gd

## The island of the first night of this room.
const ROOM: int = 7
const GUEST: int = CASTER
const PIGEON: int = 1
const INSPECTOR: int = 3
const MANNEQUIN: int = 4
const NEST: NodePath = ^"GeneratedModules/Module05AisleC/Nests/NestSpot1"
## In the open south of the parking lot, and what the inspector faces from there.
const POST: Vector3 = Vector3(4.0, 0.05, 2.0)
const AHEAD: Vector3 = Vector3(4.0, 0.05, -5.0)
const RAID_SEC: float = 20.0
const ALIKE_RAD: float = 0.02
const SLOTS: Array[StringName] = PigeonClaws.SLOTS

var _route: Route


func _has_night_enemies() -> bool:
	return true


func _play() -> void:
	_net.world_seed = ROOM
	await _enter_with(2)
	_route = current_scene.get_node(^"Route") as Route
	await _both_games_have_the_same_night()
	await _moor_at_the_island()
	await _a_pigeon_steals_from_the_guest()
	await _the_guest_climbs_up_and_takes_it_back()
	await _the_inspector_stamps_the_guest()
	await _close_room()
	_finish("NIGHT ENEMIES")


func _both_games_have_the_same_night() -> void:
	var kinds: Dictionary = {1: EnemySync.Kind.PIGEON, 2: EnemySync.Kind.PIGEON,
			3: EnemySync.Kind.INSPECTOR, 4: EnemySync.Kind.MANNEQUIN}
	for number: int in kinds:
		await _until(func() -> bool:
			return _shown.all_show_of(number, "kind") == _in_each_game(kinds[number]))
		_equal(_shown.all_show_of(number, "kind"), _in_each_game(kinds[number]),
				"enemy %d of the night is the same kind in both games" % number)
	var nests: Array = _probe.shown_by(HOST, "nests")
	_equal(nests.size(), 2, "there are two nests")
	await _all_show("nests", nests, "in the same places in both games")
	var mannequin: BaseEnemy = _shown.enemies().enemy_at(MANNEQUIN)
	_equal(get_nodes_in_group(&"mannequin_spots").any(func(spot: Node3D) -> bool:
		return (spot.global_position.distance_to(mannequin.global_position) < ALIKE_M
				and absf(angle_difference(spot.global_rotation.y, mannequin.global_rotation.y)) < ALIKE_RAD)),
			true, "the mannequin stands in one of its places in the cold room, turned as it is")
	mannequin.set_physics_process(false)  # or it comes for the guest, who looks elsewhere


## Each game throws the hat its own way, and still both see it end up in the nest: only where the
## host's own lies matters to the pigeon.
func _a_pigeon_steals_from_the_guest() -> void:
	var pigeon: BaseEnemy = _shown.enemies().enemy_at(PIGEON)
	pigeon.post = (_route.get_node(NEST) as Node3D).global_position
	pigeon.put(pigeon.post)
	var below: Vector3 = NightCheck.floor_before(pigeon.post, _shown.enemies())
	_put(GUEST, below)
	await _until(func() -> bool: return _probe.own_place(GUEST).distance_to(below) < 0.5)
	_probe.tumble.rpc_id(_net.peer_at(GUEST))
	var guest: RemoteWizard = _probe.crew().wizard_at(GUEST) as RemoteWizard
	await _until(guest.is_tumbled)
	NightCheck.lay_down(_arena, guest, below)
	await _until(func() -> bool: return not _stolen().is_empty(), RAID_SEC)
	_equal(_stolen().size(), 1, "a pigeon takes one of what flew off the guest, the same in both games")
	await _until(func() -> bool:
		return _shown.all_show_of(PIGEON, "at").all(func(at: Vector3) -> bool:
			return at.distance_to(pigeon.post) < 0.3))
	_equal(_shown.all_show_of(PIGEON, "state"), _in_each_game(BaseEnemy.State.ATTACK),
			"and sits on it in its nest in both")


## The pieces of the guest that both games have in the nest.
func _stolen() -> Array:
	var post: Vector3 = _shown.enemies().enemy_at(PIGEON).post
	return SLOTS.filter(func(slot: StringName) -> bool:
		return _probe.all_show("loose").all(func(pieces: Dictionary) -> bool:
			return (pieces.get(_guests(slot), Vector3.INF) as Vector3).distance_to(post) < NightCheck.IN_THE_NEST_M))


static func _guests(slot: StringName) -> String:
	return "%d %s" % [GUEST + 1, slot]


func _the_guest_climbs_up_and_takes_it_back() -> void:
	var stolen: Array = _stolen()
	if stolen.is_empty():
		return
	var piece: String = _guests(stolen[0])
	var up_there: Vector3 = _shown.enemies().enemy_at(PIGEON).post + NightCheck.ON_THE_EDGE
	_put(GUEST, up_there)
	await _until(func() -> bool: return _probe.own_place(GUEST).distance_to(up_there) < 1.0)
	await _aim_at_place(GUEST, (_probe.shown_by(GUEST, "loose") as Dictionary)[piece])
	await _tap(GUEST, KEY_W)  # a wizard faces the way they last walked
	await _tap(GUEST, KEY_E)
	var is_gone: Callable = func(pieces: Dictionary) -> bool: return not pieces.has(piece)
	await _until(func() -> bool: return _probe.all_show("loose").all(is_gone))
	_equal(_probe.all_show("loose").map(is_gone), _in_each_game(true),
			"whoever climbs up there has it back on in both games")


func _the_inspector_stamps_the_guest() -> void:
	var inspector: Inspector = _shown.enemies().enemy_at(INSPECTOR) as Inspector
	_put(GUEST, _lot(AHEAD))
	await _until(func() -> bool: return _probe.own_place(GUEST).distance_to(_lot(AHEAD)) < 0.5)
	(_probe as BookProbe).put_aside_hats_and_beards.rpc_id(_net.peer_at(GUEST), _lot(AHEAD) + Vector3(6.0, 0.6, 0.0))
	_drop(CarryHands.of(_probe.crew().wizard_at(GUEST)).global_transform * Vector3(0.0, 0.5, -1.1))
	await _wait(0.5)
	await _tap(GUEST, KEY_E)
	await _held_by(GUEST, "the guest has the grimoire")
	inspector.put(_lot(POST))
	inspector.rotation = Vector3.ZERO
	await _until(func() -> bool:
		return _shown.all_show_of(INSPECTOR, "state") == _in_each_game(BaseEnemy.State.CHASE))
	_equal(_shown.all_show_of(INSPECTOR, "state"), _in_each_game(BaseEnemy.State.CHASE),
			"the inspector is after them in both games")
	await _until(func() -> bool: return _probe.count(GUEST, "tumbled", true) == 2)
	_equal(_probe.count(GUEST, "tumbled", true), 2, "stamped, they fall over in both")
	await _held_by(NOBODY, "and the grimoire is out of their hands")

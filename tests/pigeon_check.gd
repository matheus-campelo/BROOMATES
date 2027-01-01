extends NightCheck # order: 59 # green: ^PIGEON SUMMARY: [1-9][0-9]* passed, 0 failed
## The pigeons of a night: where they nest, what they steal, and every way to get it back.
## Intent: docs/GDD.md 5.1 ("rasantes mirando chapéus, barbas soltas e itens brilhantes. Rouba
## e foge para ninho elevado", and against it "Empurrão, arremessar item, escalar ao ninho e
## recuperar"), 3.2 for the horn that scares them and the hen that lures them, and
## docs/PROGRESS.md M3.7. And BROO-138: a pigeon that Troca de Lugar leaves on a roof gets
## itself off it.
## Run: godot --headless --path . --script res://tests/pigeon_check.gd

const PIGEON: EnemySync.Kind = EnemySync.Kind.PIGEON
const PUSH: int = 0
## In the aisles, 2.05 m up.
const NEST: NodePath = ^"Module05AisleC/Nests/NestSpot1"
const OTHER_ROOM: NodePath = ^"Module03AisleA/Nests/NestSpot1"
const OPEN_LOT: Vector3 = Vector3(0.0, 0.1, 6.0)
## Over its feet, which the edge of the shelf covers.
const HEAD_M: float = 1.5
const RAID_SEC: float = 60.0
## Long enough for a pigeon that wants something to be on its way.
const LOOKS_TICKS: int = 90
const ROOF_M: float = 4.5

var _pigeon: Pigeon
## On the floor before the nest.
var _below: Vector3


func _has_night_enemies() -> bool:
	return true


func _run() -> void:
	await _open_island()
	await _every_night_has_its_enemies()
	await _moor_at_the_island()
	_hasten(true)
	await _every_nest_is_in_reach()
	await _it_wants_what_glitters_and_was_held()
	await _another_leaves_it_that()
	await _from_another_room_it_finds_home()
	await _it_steals_a_hat_and_a_wizard_takes_it_back()
	for way: Callable in [_push_it, _throw_at_it, _blow_the_horn, _wind_up_the_hen]:
		await _it_has_the_can_in_the_nest()
		await way.call()
	await _it_gets_off_a_roof()
	_hasten(false)
	await _close_island("PIGEON")


## In rooms of the market, never in the parking lot where the group lands.
func _every_night_has_its_enemies() -> void:
	var nights: Array[String] = []
	for night: int in [1, 2, 3]:
		_game.start_night(1, night)
		await _ticks(3)
		var here: Array[Node] = get_nodes_in_group(BaseEnemy.GROUP)
		var pigeons: Array[Node] = here.filter(func(enemy: Node) -> bool: return enemy is Pigeon)
		_equal([pigeons.size(), here.size()], [2, 4],
				"night %d has two pigeons, an inspector and a mannequin" % night)
		_equal(pigeons.all(func(pigeon: Node3D) -> bool: return _is_beside(pigeon, &"nest_spots", 0.3)),
				true, "each pigeon in a nest")
		_equal(here.filter(func(enemy: Node) -> bool: return enemy is Inspector).all(
				func(inspector: Node3D) -> bool: return _is_beside(inspector, SpellAltar.GROUP, 2.5)),
				true, "the inspector by an altar")
		_equal(here.filter(func(enemy: Node) -> bool: return enemy is Mannequin).map(
				func(mannequin: Node3D) -> bool: return _is_beside(mannequin, &"mannequin_spots", 0.3)),
				[true], "and the mannequin in one of its places")
		nights.append(str(pigeons.map(_room_of)))
	_equal(nights[0] != nights[1] and nights[1] != nights[2], true, "in other rooms every night: %s" % ", ".join(nights))
	_game.start_night(1, 1)
	_enemies.clear()


func _room_of(pigeon: Node3D) -> StringName:
	var spots: Array[Node] = get_nodes_in_group(&"nest_spots")
	spots.sort_custom(func(one: Node3D, other: Node3D) -> bool:
		return (one.global_position.distance_to(pigeon.global_position)
				< other.global_position.distance_to(pigeon.global_position)))
	return spots[0].owner.name


func _is_beside(enemy: Node3D, group: StringName, near_m: float) -> bool:
	return get_nodes_in_group(group).filter(_route.island_builder.is_ancestor_of).any(
			func(spot: Node3D) -> bool: return spot.global_position.distance_to(enemy.global_position) < near_m)


## A pigeon for each nest that a night can pick, and a can on the floor before it.
func _every_nest_is_in_reach() -> void:
	var nests: Array[Node] = get_nodes_in_group(&"nest_spots").filter(func(spot: Node3D) -> bool:
		return (_route.island_builder.is_ancestor_of(spot)
				and spot.position.y <= NightEnemies.HIGHEST_NEST_M))
	var can: ItemData = load("res://data/items/expired_can.tres") as ItemData
	var cans: Array[ItemData] = []
	cans.resize(nests.size())
	cans.fill(can)
	_loot.lay_out(cans)
	var thieves: Array[Pigeon] = []
	for index: int in nests.size():
		var nest: Vector3 = (nests[index] as Node3D).global_position
		_arena.place(_loot.loot[index], floor_before(nest, _enemies) + Vector3.UP * 0.4,
				BodySnapshot.Move.LAID_OUT)
		_loot.loot[index].last_holder = 1
		thieves.append(_enemies.add(PIGEON, nest) as Pigeon)
	await _until(func() -> bool: return thieves.all(_sits_on_loot), RAID_SEC)
	_equal(thieves.map(func(thief: Pigeon) -> bool: return _sits_on_loot(thief)),
			thieves.map(func(_thief: Pigeon) -> bool: return true),
			"from each of the %d low nests a pigeon gets a can and brings it home" % nests.size())
	_enemies.clear()


func _sits_on_loot(thief: Pigeon) -> bool:
	return thief.global_position.distance_to(thief.post) < 0.3 and _loot.loot.any(
			func(piece: LootItem) -> bool: return (piece.is_in_group(LootItem.GRABBABLE)
			and piece.global_position.distance_to(thief.post) < IN_THE_NEST_M))


## A battery does not glitter, and what nobody had in hands yet is safe.
func _it_wants_what_glitters_and_was_held() -> void:
	_loot.lay_out([load("res://data/items/expired_can.tres") as ItemData,
			load("res://data/items/car_battery.tres") as ItemData])
	var nest: Vector3 = (_route.island_builder.get_node(NEST) as Node3D).global_position
	_below = floor_before(nest, _enemies)
	_pigeon = _enemies.add(PIGEON, nest) as Pigeon
	_pigeon.data = _pigeon.data.duplicate() as EnemyData
	_pigeon.data.idle_s = INF
	_arena.place(_loot.loot[0], _below + Vector3.UP * 0.4, BodySnapshot.Move.LAID_OUT)
	_arena.place(_loot.loot[1], _below + Vector3(0.0, 0.4, 1.2), BodySnapshot.Move.LAID_OUT)
	_loot.loot[1].last_holder = 1
	await _ticks(LOOKS_TICKS)
	_equal(_pigeon.state, BaseEnemy.State.IDLE, "a battery and a can that nobody touched leave it cold")
	_arena.place(_loot.loot[1], _lot(OPEN_LOT), BodySnapshot.Move.LAID_OUT)
	_arena.place(_wizard, _below, BodySnapshot.Move.LAID_OUT)
	await _ticks(10)
	hand_over(_arena, _wizard, _loot.loot[0])
	await _ticks(LOOKS_TICKS)
	_equal(_pigeon.state, BaseEnemy.State.IDLE, "and it takes nothing out of anybody's hands")
	CarryHands.of(_wizard).force_drop()
	await _until(_has_the_can)
	_equal(_has_the_can(), true, "but the can that somebody put down it takes to its nest")


## Right before the nest, where it sees the can.
func _another_leaves_it_that() -> void:
	_arena.place(_wizard, _lot(OPEN_LOT), BodySnapshot.Move.LAID_OUT)
	var other: Pigeon = _enemies.add(PIGEON, _below) as Pigeon
	await _ticks(LOOKS_TICKS)
	_equal([other.state, _has_the_can()], [BaseEnemy.State.IDLE, true], "and another pigeon leaves it that")
	_enemies._remove(_enemies.number_of(other))


func _from_another_room_it_finds_home() -> void:
	var there: Vector3 = floor_before(
			(_route.island_builder.get_node(OTHER_ROOM) as Node3D).global_position, _enemies)
	_pigeon.put(there + Vector3.UP)
	_pigeon._rest_s = 0.0
	_arena.place(_loot.loot[0], there + Vector3.UP * 0.4, BodySnapshot.Move.LAID_OUT)
	await _until(_has_the_can, RAID_SEC)
	_equal(_has_the_can(), true, "from another room it brings the can through the doors to its nest")


func _has_the_can() -> bool:
	return _pigeon.state == BaseEnemy.State.ATTACK and _sits_on_loot(_pigeon)


func _it_steals_a_hat_and_a_wizard_takes_it_back() -> void:
	_loot.lay_out([])
	_pigeon.put(_pigeon.post)
	_arena.place(_wizard, _below, BodySnapshot.Move.LAID_OUT)
	SpellEffect.knock_over(_wizard, Vector3.UP)
	lay_down(_arena, _wizard, _below)
	var worn: WizardCosmetics = _wizard.get_node(^"WizardCosmetics") as WizardCosmetics
	await _until(func() -> bool:
		return stolen_from(_wizard, _pigeon.post).size() == 1 and not _wizard.is_tumbled())
	var stolen: Array[StringName] = stolen_from(_wizard, _pigeon.post)
	_equal(stolen.size(), 1, "it takes the hat or the beard of whoever fell over to its nest")
	if stolen.is_empty():
		return
	await climb_to(self, _wizard, _pigeon, stolen[0])
	press_key(KEY_E, true)
	await _until(func() -> bool: return not worn.is_detached(stolen[0]))
	press_key(KEY_E, false)
	_equal(worn.is_detached(stolen[0]), false, "and whoever climbs up there takes it back with the key")
	for slot: StringName in PigeonClaws.SLOTS:
		worn.recover(slot)
	_loot.lay_out([load("res://data/items/expired_can.tres") as ItemData,
			load("res://data/items/broken_part.tres") as ItemData])


func _it_has_the_can_in_the_nest() -> void:
	_pigeon.put(_pigeon.post)
	_pigeon._rest_s = 0.0
	_arena.place(_wizard, _lot(OPEN_LOT), BodySnapshot.Move.LAID_OUT)
	_arena.place(_loot.loot[0], _below + Vector3.UP * 0.4, BodySnapshot.Move.LAID_OUT)
	_loot.loot[0].last_holder = 1
	await _until(_has_the_can)
	_equal(_has_the_can(), true, "it has the can again")


func _push_it() -> void:
	var economy: EconomyManagerNode = root.get_node(^"EconomyManager") as EconomyManagerNode
	economy.pages = {&"telekinetic_push": 2}
	economy.equipped = [&"telekinetic_push"]
	_arena.place(_wizard, _below, BodySnapshot.Move.LAID_OUT)
	await _ticks(LOOKS_TICKS)
	(current_scene.get_node(^"SpellSync") as SpellSync).request_cast.rpc_id(
			NetworkManagerNode.HOST_ID, PUSH, _aim_from(Winch.eye_of(_wizard)))
	await _loses_it("a push from the floor gets the can out of its nest")


func _throw_at_it() -> void:
	_arena.place(_wizard, _below, BodySnapshot.Move.LAID_OUT)
	await _ticks(LOOKS_TICKS)
	hand_over(_arena, _wizard, _loot.loot[1])
	await _ticks(LOOKS_TICKS)
	(current_scene.get_node(^"CrateSync") as CrateSync).hands_for(_wizard, PlayerHands.Act.THROW,
			-1, _aim_from(Winch.eye_of(_wizard)), 1.0)
	await _loses_it("so does a broken part that is thrown at it")
	_equal(_pigeon.state, BaseEnemy.State.STUNNED, "which knocks it over")


func _aim_from(there: Vector3) -> Vector3:
	return (_pigeon.global_position + Vector3.UP * HEAD_M - there).normalized()


func _blow_the_horn() -> void:
	_noise.emit_noise(_below, 25.0, &"horn")
	await _loses_it("the Arcane Horn makes it let go")
	var from_m: float = _pigeon.global_position.distance_to(_below)
	await _until(func() -> bool: return _pigeon.global_position.distance_to(_below) > from_m + 3.0)
	var away_m: float = _pigeon.global_position.distance_to(_below)
	_equal(away_m > from_m + 3.0, true, "and fly away from it (%.1f m, then %.1f)" % [from_m, away_m])


func _wind_up_the_hen() -> void:
	_noise.emit_noise(_below, 15.0, &"bait")
	await _loses_it("the wind-up hen makes it let go too")
	await _until(func() -> bool: return _pigeon.state == BaseEnemy.State.IDLE)
	var off_m: float = _pigeon.global_position.distance_to(_below)
	_equal(off_m < 3.5, true, "and come to see her (%.1f m from her)" % off_m)


## Put there as a swap does, with nothing left to steal, on its usual rounds.
func _it_gets_off_a_roof() -> void:
	_loot.lay_out([])
	_arena.place(_wizard, _lot(OPEN_LOT), BodySnapshot.Move.LAID_OUT)
	_pigeon.data = load("res://data/enemies/pigeon.tres") as EnemyData
	_pigeon.put(roof_spot(_route))
	await _until(func() -> bool: return not is_up_high(_pigeon), RAID_SEC)
	_equal(is_up_high(_pigeon), false, "left on a roof by a swap, it gets off it")


## Higher than where its flight takes it.
func is_up_high(pigeon: Pigeon) -> bool:
	return _route.island.to_local(pigeon.global_position).y > ROOF_M


func _loses_it(text: String) -> void:
	await _until(func() -> bool: return not _pigeon._claws.is_full())
	_equal(_pigeon._claws.is_full(), false, text)

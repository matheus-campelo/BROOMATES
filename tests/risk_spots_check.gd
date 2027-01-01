extends SceneTree # seconds: 13 # green: ^SUMMARY: [1-9][0-9]* passed, 0 failed
## Where the night's best loose piece lies, over many nights of the game's own LootSync, alone
## on an island. Intent: issue 80, criterion 1, and docs/GDD.md 4.2: whenever the night draws a
## place in the cold room or the manager's office, that piece is there, and nothing else about
## the draw changes.

const NIGHTS: int = 300
const RISKY: Array[String] = ["module_06_cold_storage", "module_09_manager_office"]
const LOAD_TICKS: int = 300

var _passed: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var missing: Array = EconomyManagerNode.DATA.place_risk.keys().filter(
			func(id: StringName) -> bool:
				return not ResourceLoader.exists("res://scenes/world/modules/%s.tscn" % id))
	_equal(missing, [], "every module that has a risk of its own is one of the island's")
	(root.get_node(^"NetworkManager") as NetworkManagerNode).start_local_training()
	change_scene_to_file("res://scenes/main/online_world.tscn")
	for tick: int in LOAD_TICKS:
		await process_frame
		if current_scene != null and current_scene.has_node(^"LootSync"):
			break
	for tick: int in 10:
		await physics_frame
	_lay_out_many(current_scene.get_node(^"LootSync") as LootSync)
	print("SUMMARY: %d passed, %d failed" % [_passed, _failures])
	quit(0 if _failures == 0 else 1)


func _lay_out_many(sync: LootSync) -> void:
	var locked_at: Node3D = get_first_node_in_group(LootSync.LOCKED_SPOTS) as Node3D
	var offered: int = 0
	var left_out: int = 0
	var moved_draw: int = 0
	var behind_the_door: int = 0
	var generator_nights: int = 0
	for night: int in NIGHTS:
		sync._dice.seed = IslandLayout.seed_of_night(night, 1)
		var pieces: Array[ItemData] = NightPool.draw(sync._dice)
		# The places that the night draws, before any piece trades.
		var spots: Array[Node] = get_nodes_in_group(LootSync.SPOTS)
		var state: int = sync._dice.state
		IslandLayout.shuffle(spots, sync._dice)
		sync._dice.state = state
		sync.lay_out(pieces)
		var locked: ItemData = null
		if LootSync.GENERATOR in pieces:
			generator_nights += 1
			for piece: ItemData in pieces:
				if piece != LootSync.GENERATOR and (locked == null
						or piece.base_value > locked.base_value):
					locked = piece
		var drawn: Array = []
		var used: Array = []
		var best: LootItem = null
		var risky_drawn: bool = false
		for index: int in pieces.size():
			var item: LootItem = sync.loot[index]
			if item.data == locked and locked != null:
				behind_the_door += int(item.global_position.distance_to(locked_at.global_position) < 0.3)
				continue
			var spot: Node3D = spots[index] as Node3D
			drawn.append(spot.global_position.snappedf(0.1))
			used.append(item.global_position.snappedf(0.1))
			risky_drawn = risky_drawn or _module_of(spot) in RISKY
			if best == null or item.data.base_value > best.data.base_value:
				best = item
		drawn.sort()
		used.sort()
		moved_draw += int(drawn != used)
		if not risky_drawn:
			continue
		offered += 1
		left_out += int(not _lies_risky(sync, best.data.base_value, locked))
	_equal([offered > NIGHTS / 2, left_out], [true, 0],
			"the best loose piece is in the cold room or the office whenever one of their places is drawn")
	_equal(moved_draw, 0, "in the places that the night drew and no others")
	_equal([generator_nights > 0, behind_the_door], [true, generator_nights],
			"and on a generator night the best piece stays behind the door")


## Two pieces may be worth the same: any open one of that worth will do.
func _lies_risky(sync: LootSync, coins: int, locked: ItemData) -> bool:
	for item: LootItem in sync.loot:
		if item.data == null or item.data == locked or item.data.base_value != coins:
			continue
		for spot: Node in get_nodes_in_group(LootSync.SPOTS):
			if (_module_of(spot) in RISKY
					and (spot as Node3D).global_position.distance_to(item.global_position) < 0.3):
				return true
	return false


func _module_of(spot: Node) -> String:
	return spot.owner.scene_file_path.get_file().get_basename()


func _equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("PASS %s" % label)
	else:
		_failures += 1
		print("FAIL %s: got %s, expected %s" % [label, actual, expected])

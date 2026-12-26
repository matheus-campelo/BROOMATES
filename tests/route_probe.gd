class_name RouteProbe
extends EnemyProbe
## EnemyProbe for route_effects_check: also tells what each game shows of the loot and of the
## light: whether its sun is up, which lights are on by the island and who has a lantern.


func _observe() -> Dictionary:
	var report: Dictionary = super()
	var world: Node = get_tree().current_scene
	var loot: Array[LootItem] = (world.get_node(^"LootSync") as LootSync).loot
	var pieces: Array[LootItem] = loot.filter(func(item: LootItem) -> bool: return item.is_visible_in_tree())
	report.merge({
		"loot": pieces.map(func(item: LootItem) -> int: return item.worth()),
		"loot_at": pieces.map(func(item: LootItem) -> Vector3: return item.global_position),
		"sun": (world.get_node(^"Sun") as Light3D).is_visible_in_tree(),
		"lamps": _lit(world, false),
		"posts": _lit(world, true),
		"lanterns": _lanterns(),
	})
	return report


## How many of the lights of the island are on: its lanterns, or all the others.
func _lit(world: Node, are_lanterns: bool) -> int:
	var lights: Array[Node] = world.get_node(^"Route").find_children("*", "Light3D", true, false) \
			+ world.get_node(^"PuzzleSync").find_children("*", "Light3D", true, false)
	return lights.filter(func(light: Light3D) -> bool:
		return light.is_visible_in_tree() and light.is_in_group(&"warding_lights") == are_lanterns).size()


## The slots of whoever has one on the belt, and nothing is on the belt of who lies far from it.
func _lanterns() -> Array[int]:
	var slots: Array[int] = []
	for body: Node3D in get_tree().get_nodes_in_group(&"players"):
		var lanterns: Array[Node] = body.find_children("LentLantern", "", true, false)
		if lanterns.size() == 1 and (lanterns[0] as Node3D).global_position.distance_to(body.global_position) < 1.0:
			slots.append(_slot_shown(body))
	slots.sort()
	return slots

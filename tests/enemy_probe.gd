class_name EnemyProbe
extends SpellProbe
## SpellProbe for enemy_sync_check: also tells what each game shows of every enemy, by its
## number in EnemySync.


func enemies() -> EnemySync:
	return get_tree().current_scene.get_node(^"EnemySync") as EnemySync


func _observe() -> Dictionary:
	var report: Dictionary = super()
	var seen: Dictionary[int, Dictionary] = {}
	for node: Node in get_tree().get_nodes_in_group(BaseEnemy.GROUP):
		if node.is_queued_for_deletion():
			continue
		var enemy: BaseEnemy = node as BaseEnemy
		var aura: Node3D = enemy.get_node_or_null(^"SpellFloatAura") as Node3D
		seen[enemies().number_of(enemy)] = {
			"at": enemy.global_position,
			"state": enemy.state,
			"floats": aura != null and aura.is_visible_in_tree(),
		}
	report["enemies"] = seen
	return report


## Of that enemy, in each game. Null where there is none.
func all_show_of(number: int, what: String) -> Array:
	return all_show("enemies").map(func(seen: Dictionary) -> Variant:
		return (seen.get(number, {}) as Dictionary).get(what))

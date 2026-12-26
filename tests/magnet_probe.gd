class_name MagnetProbe
extends ItemProbe
## ItemProbe for magnet_check: also tells where each game shows the shopping carts and the mines.


func carts() -> Array[Node]:
	return get_tree().get_nodes_in_group(LootSync.CARTS)


func mines() -> Array[Node]:
	return get_tree().get_nodes_in_group(TrapSync.MINES)


func _observe() -> Dictionary:
	var report: Dictionary = super()
	report["carts_at"] = carts().map(_place_of)
	report["mines_at"] = mines().map(_place_of)
	return report


func _place_of(body: Node) -> Vector3:
	return (body as Node3D).global_position

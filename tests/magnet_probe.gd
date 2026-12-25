class_name MagnetProbe
extends ItemProbe
## ItemProbe for magnet_check: also tells where each game shows the shopping carts.


func carts() -> Array[Node]:
	return get_tree().get_nodes_in_group(LootSync.CARTS)


func _observe() -> Dictionary:
	var report: Dictionary = super()
	report["carts_at"] = carts().map(func(cart: Node) -> Vector3:
		return (cart as Node3D).global_position)
	return report

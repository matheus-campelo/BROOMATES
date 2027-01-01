class_name SaleProbe
extends BookProbe
## BookProbe for the checks of the night's sale: also tells what each game shows of the
## loot and of its damage, slot by slot, of the Guild's two screens, of the stamps in
## anybody's contract, of the broom they have and of the island of the night.

var _losses: Array[int] = []
var _hears_hits: bool = false


func loot() -> Array[LootItem]:
	return (get_tree().current_scene.get_node(^"LootSync") as LootSync).loot


func desk() -> SaleCounter:
	return get_tree().current_scene.get_node(^"HubIsland/Office/SaleCounter") as SaleCounter


func stands() -> Array[Node]:
	return get_tree().get_nodes_in_group(BroomStand.GROUP)


## Where each module of the island of the night stands.
func market() -> Array:
	return (get_tree().current_scene.get_node(^"Route") as Route).island_builder.built_modules.map(
			func(module: Node3D) -> Vector3: return module.global_position)


func _observe() -> Dictionary:
	var report: Dictionary = super()
	if not _hears_hits:
		_hears_hits = true
		get_tree().current_scene.get_node(^"VfxDirector").child_entered_tree.connect(_count_loss)
	var kit: Node3D = broom().get_node_or_null(^"Visual/Kit") as Node3D
	report.merge({
		"kinds": loot().map(func(item: LootItem) -> StringName:
			return item.data.id if item.is_visible_in_tree() else &""),
		"loot": loot().map(func(item: LootItem) -> int: return item.worth()),
		"looks": loot().map(_looks_shown),
		"loot_at": loot().map(func(item: LootItem) -> Vector3: return item.global_position),
		"losses": _losses,
		"market": market(),
		"news": (get_tree().get_first_node_in_group(RadioFenda.RADIOS).get_node(^"News") as SignBoard).body,
		"daylight": snappedf((get_tree().current_scene.get_node(^"WorldEnvironment") as WorldEnvironment)
				.environment.ambient_light_energy, 0.01),
		"page_screen": _written_on(desk().get_node(^"PageScreen") as CrtScreen),
		"sale_screen": _written_on(desk().get_node(^"SaleScreen") as CrtScreen),
		"stamps": _stamps_in_hands(),
		"coins": (get_node(^"/root/EconomyManager") as EconomyManagerNode).balance,
		"flown": [broom().data.id, kit.scene_file_path.get_file() if kit != null else ""],
		"stands": stands().map(func(stand: Node) -> String:
			return (stand.get_node(^"Sign/Mark") as Label3D).text),
	})
	return report


## The ones of LootWear that are drawn.
func _looks_shown(item: LootItem) -> Array[String]:
	return LootWear.NAMES.filter(func(look: String) -> bool:
		var model: Node3D = item.find_child(look, true, false) as Node3D
		return model != null and model.is_visible_in_tree())


## The text is written right after the effect is added.
func _count_loss(effect: Node) -> void:
	if effect is LostValue:
		(func() -> void:
			_losses.append((effect.get_node(^"Coins") as Label3D).text.trim_prefix("−").to_int())
		).call_deferred()


## Whatever can be read on it, but for its title.
func _written_on(screen: CrtScreen) -> String:
	return " | ".join(["Big", "Names", "Values", "Foot", "Mark"].map(func(what: String) -> String:
		var label: Label3D = screen.get_node(what) as Label3D
		return label.text.replace("\n", " + ") if label.visible else "").filter(
			func(text: String) -> bool: return not text.is_empty()))


## Of whoever holds up the back of the contract.
func _stamps_in_hands() -> Array[String]:
	var stamps: Array[String] = []
	for body: Node in get_tree().get_nodes_in_group(&"players"):
		var sheet: Node3D = CarryHands.of(body).get_node(^"GuildContract/Sheet") as Node3D
		if sheet.is_visible_in_tree() and is_equal_approx(absf(sheet.rotation.y), PI):
			for stamp: Node in sheet.get_node(^"Back").get_children():
				if stamp.name.begins_with("Stamp") and (stamp as Node3D).visible:
					stamps.append("%s · %s" % [(stamp.get_node(^"Name") as Label3D).text,
							(stamp.get_node(^"Who") as Label3D).text])
	return stamps


## From wherever that player is: what any of them may ask for at a counter, and what only
## the host may tell.
@rpc("authority", "call_remote", "reliable")
func cheat_at_sale(victim: int) -> void:
	var world: Node = get_tree().current_scene
	var sale: NightSale = world.get_node(^"NightSale") as NightSale
	var shop: BroomShop = world.get_node(^"BroomShop") as BroomShop
	var host: int = NetworkManagerNode.HOST_ID
	sale.request_page.rpc_id(host)
	sale.request_sale.rpc_id(host)
	for id: StringName in [&"turbo_broom", &"apprentice_broom", &"no_such_broom"]:
		shop.request_broom.rpc_id(host, id)
	for target: int in [host, victim]:
		sale.share_page.rpc_id(target, 99, true)
		sale.share_sale.rpc_id(target, 99999, NightSale.Outcome.QUOTA_PAID, PackedInt32Array([2, 9, 2, 9, 2, 9]))
		shop.share_purchase.rpc_id(target, &"turbo_broom")
		(world.get_node(^"GrimoireSync") as GrimoireSync).share_bucket.rpc_id(target)

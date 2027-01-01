class_name HubProbe
extends SaleProbe
## SaleProbe for hub_terminals_check: also tells what each game shows of the Star Map, of
## the radio, of the stands beside the mirror and of what is on every head and chin.

const SLOTS: Dictionary[StringName, StringName] = {&"hat": &"HatBone", &"beard": &"BeardBone"}

## Every announcement of the radio since the game opened.
var _heard: Array[String] = []


func _ready() -> void:
	super()
	(get_node(^"/root/AudioManager") as AudioManagerNode).caption_heard.connect(
			func(caption: String, at: Vector3) -> void:
				if not at.is_finite():
					_heard.append(caption))


func star_map() -> StarMap:
	return get_tree().current_scene.get_node(^"HubIsland/Office/StarMap") as StarMap


func stand_of(id: StringName) -> CosmeticStand:
	for stand: CosmeticStand in get_tree().get_nodes_in_group(CosmeticStand.GROUP):
		if stand.cosmetic.id == id:
			return stand
	return null


## Where the game of `viewer` shows the loose hat or beard.
func loose_piece(viewer: int, slot: StringName) -> Vector3:
	return _report(viewer)["loose"].get(slot, Vector3.INF)


func _observe() -> Dictionary:
	var report: Dictionary = super()
	var marks: Dictionary[StringName, String] = {}
	for stand: CosmeticStand in get_tree().get_nodes_in_group(CosmeticStand.GROUP):
		marks[stand.cosmetic.id] = (stand.get_node(^"Tag/Mark") as Label3D).text
	var worn: Dictionary[int, Array] = {}
	for body: Node in get_tree().get_nodes_in_group(&"players"):
		worn[_slot_shown(body)] = SLOTS.keys().map(func(slot: StringName) -> String:
			return _on_bone(body, slot))
	var loose: Dictionary[StringName, Vector3] = {}
	for prop: DetachedProp in get_tree().get_nodes_in_group(&"detached_cosmetic"):
		loose[prop.slot] = prop.global_position
	report.merge({
		"routes": _on_the_map(),
		"map_title": (star_map().get_node(^"Screen/Title") as Label3D).text,
		"marks": marks,
		"news": (get_tree().get_nodes_in_group(RadioFenda.RADIOS)[0].get_node(^"News") as SignBoard).body,
		"heard": _heard,
		"worn": worn,
		"loose": loose,
	})
	return report


## [what each star says, which one is lit, the modifiers written below].
func _on_the_map() -> Array:
	var chart: ShaderMaterial = (star_map().get_node(^"Chart") as MeshInstance3D).material_override as ShaderMaterial
	return [["Star1", "Star2", "Star3", "Star4"].map(func(star: String) -> String:
			return (star_map().get_node(star + "/Risk") as Label3D).text),
		chart.get_shader_parameter(&"picked"),
		["Modifier1", "Modifier2"].filter(func(row: String) -> bool:
			return (star_map().get_node(row) as Node3D).visible).map(func(row: String) -> String:
				return (star_map().get_node(row + "/Name") as Label3D).text)]


## "own" for what the wizard comes with, the name of the piece for another one, and
## nothing while it is off.
func _on_bone(body: Node, slot: StringName) -> String:
	var skeleton: Node = body.get_node(^"VisualRoot").find_children("*", "Skeleton3D", true, false)[0]
	var pieces: Array[String] = []
	if (skeleton.get_node(String(slot)) as Node3D).visible:
		pieces.append("own")
	for mount: Node in skeleton.find_children("*", "BoneAttachment3D", false, false):
		if (mount as BoneAttachment3D).bone_name == SLOTS[slot] and not mount.is_queued_for_deletion():
			for piece: Node in mount.get_child(0).get_children():
				if (piece as Node3D).visible:
					pieces.append(String(piece.name))
	return " + ".join(pieces)


## From wherever that player is: what any of them may ask for at the map, at the stands
## and at window 1, and what only the host may tell.
@rpc("authority", "call_remote", "reliable")
func cheat_at_hub(victim: int) -> void:
	var world: Node = get_tree().current_scene
	var routes: RouteChoice = world.get_node(^"RouteChoice") as RouteChoice
	var wardrobe: Wardrobe = world.get_node(^"Wardrobe") as Wardrobe
	var game: GameManagerNode = get_node(^"/root/GameManager") as GameManagerNode
	var host: int = NetworkManagerNode.HOST_ID
	routes.request_route.rpc_id(host)
	wardrobe.request_cosmetic.rpc_id(host, &"top_hat")
	wardrobe.request_cosmetic.rpc_id(host, &"no_such_hat")
	(world.get_node(^"NightSale") as NightSale).request_page.rpc_id(host)
	var forged: Dictionary[int, Dictionary] = {0: {&"hat": &"leaky_bucket"}, 1: {&"hat": &"leaky_bucket"}}
	var pages: Dictionary[StringName, int] = {&"swap": 2}
	var equipped: Array[StringName] = [&"swap"]
	var cosmetics: Array[StringName] = [&"leaky_bucket"]
	for target: int in [host, victim]:
		routes.share_route.rpc_id(target, 7, 2, 1)
		wardrobe.share_looks.rpc_id(target, forged, 0)
		game.share_goods.rpc_id(target, pages, equipped, cosmetics)

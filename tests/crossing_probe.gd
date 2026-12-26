class_name CrossingProbe
extends SaleProbe
## SaleProbe for the checks with clouds that blow: also tells where each game shows the broom,
## the debris, the clouds on the way and at the edges of the island and the chests on their
## balloons, what the clouds are doing, and which captions it heard.

const RESTS: String = "rests"
const WARNS: String = "draws breath"
const BLOWS: String = "blows"

var _captions: Array[String] = []


func _ready() -> void:
	super()
	get_node(^"/root/AudioManager").connect(&"caption_heard",
			func(caption: String, _at: Vector3) -> void: _captions.append(caption))


func crossing() -> Crossing:
	return get_tree().current_scene.get_node(^"Crossing") as Crossing


func gusts() -> Array[Node]:
	return crossing().find_children("*", "Gust", false, false)


## Those of the gale, around the island.
func edge_gusts() -> Array[Node]:
	return crossing().get_node(^"EdgeGusts").get_children()


## What each game shows that cloud doing.
func each_shows_doing(gust: Gust) -> Array:
	var on_the_way: int = gusts().find(gust)
	var index: int = on_the_way if on_the_way >= 0 else edge_gusts().find(gust)
	return all_show("gusts_do" if on_the_way >= 0 else "edges_do").map(
			func(doing: Array) -> String: return doing[index] if index < doing.size() else "")


## The chests that hang on the way, after all the loot of the island.
func chests() -> Array[LootItem]:
	return loot().filter(func(item: LootItem) -> bool: return item.is_in_group(SkyChests.GROUP))


func _observe() -> Dictionary:
	var report: Dictionary = super()
	var debris: Array[Node] = crossing().get_node(^"DebrisField").get_children()
	report.merge({
		"broom_at": broom().global_position,
		"gusts_at": gusts().map(func(gust: Node3D) -> Vector3: return gust.global_position),
		"gusts_do": gusts().map(_shown_doing),
		"edges_at": edge_gusts().map(func(gust: Node3D) -> Vector3: return gust.global_position),
		"edges_do": edge_gusts().map(_shown_doing),
		# Their bodies: without a screen, a MultiMesh answers no place.
		"debris_at": debris.map(func(piece: Node3D) -> Vector3: return piece.global_position),
		"chests_at": chests().map(func(chest: LootItem) -> Vector3: return chest.global_position),
		"balloons": chests().map(_is_on_a_balloon),
		"rushes": _is_streaming(crossing().find_children("*", "FanGust", false, false)[0]),
		"captions": _captions,
	})
	return report


## What a player sees of its wind: a few slow streaks come before all of them.
func _shown_doing(gust: Node) -> String:
	if not _is_streaming(gust.get_node(^"FanGust")):
		return RESTS
	return WARNS if (gust.get_node(^"FanGust/Lines") as GPUParticles3D).amount_ratio < 1.0 else BLOWS


## A guest that has just entered shows none until it hears what each piece of loot is.
func _is_on_a_balloon(chest: LootItem) -> bool:
	var balloon: Node3D = chest.find_child("Use", true, false) as Node3D
	return balloon != null and balloon.is_visible_in_tree()


func _is_streaming(wind: Node) -> bool:
	return (wind.get_node(^"Lines") as GPUParticles3D).emitting

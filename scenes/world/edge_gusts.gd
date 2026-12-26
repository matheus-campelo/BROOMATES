class_name EdgeGusts
extends Node3D
## The clouds that the gale brings to the island (GDD 4.2, CONTRACTS 7.11): the same as on the
## way there, out over the abyss and blowing in, so that no wind ever takes anybody off the
## edge. They blow by turns, one at a time, so that whoever hears a breath looks for one
## cloud. The seed of the night says which places have one.
##
## Tree: Route > Island > Marker3D in the group gust_spots: on an edge, its -Z points inland
##       Crossing
##       '- EdgeGusts (Node3D) > Gust, edge_gusts of them, made here
##          '- Reach (Area3D, sees the layers 2 to 6) > CollisionShape3D

const SPOTS: StringName = &"gust_spots"
const GUST: PackedScene = preload("res://scenes/world/gust.tscn")
## Layers 2 to 6: wizards, the broom, loot, loose hats and enemies.
const MOVED_LAYERS: int = 62

var gusts: Array[Gust] = []


## As the route of tonight asks for; none of them, and there is no cloud at all.
func lay(data: RouteData, tonight: RouteModifierData, night_seed: int) -> void:
	while gusts.size() > tonight.edge_gusts:
		gusts.pop_back().free()
	while gusts.size() < tonight.edge_gusts:
		gusts.append(_new_gust(data))
	var spots: Array[Node] = get_tree().get_nodes_in_group(SPOTS)
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = night_seed
	IslandLayout.shuffle(spots, dice)
	for index: int in gusts.size():
		gusts[index].strength = tonight.gust_strength_mult
		gusts[index].global_transform = (spots[index] as Node3D).global_transform.translated_local(
				Vector3.BACK * data.gust_aside_m)


## One physics tick, on every computer.
func run(time_s: float) -> void:
	for index: int in gusts.size():
		var gust: Gust = gusts[index]
		var turn: int = int(time_s / gust.data.gust_cycle_s()) % gusts.size()
		gust.run(time_s if index == turn else 0.0)
		if gust.phase != Gust.Phase.BLOW:
			continue
		for body: Node3D in (gust.get_node(^"Reach") as Area3D).get_overlapping_bodies():
			# The Crossing blows on the broom, less what it resists.
			if not body is Broom:
				_blow(gust, body)


## Straight along the wind, so that a wall anywhere between the cloud and them shelters.
func _blow(gust: Gust, body: Node3D) -> void:
	var there: Vector3 = AimRing.middle_of(body)
	var push: Vector3 = gust.wind_at(there)
	if push != Vector3.ZERO:
		WindPush.blow(body, push, gust.to_global(gust.to_local(there) * Vector3(1.0, 1.0, 0.0)))


func _new_gust(data: RouteData) -> Gust:
	var gust: Gust = GUST.instantiate() as Gust
	gust.data = data
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(data.gust_width_m, data.gust_width_m, data.gust_reach_m)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position.z = -data.gust_reach_m * 0.5
	var reach: Area3D = Area3D.new()
	reach.name = &"Reach"
	reach.collision_layer = 0
	reach.collision_mask = MOVED_LAYERS
	reach.monitorable = false
	reach.add_child(shape)
	gust.add_child(reach)
	add_child(gust)
	return gust

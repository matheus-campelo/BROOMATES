class_name EnemyPrey
extends RefCounted
## Whom the mannequin and the Rift Shadow go for (CONTRACTS 7.15).


## Whoever is within that far and could run: not aboard, on the hook, lying down or away.
static func nearest(tree: SceneTree, from: Vector3, within_m: float) -> CharacterBody3D:
	var nearest_one: CharacterBody3D = null
	for wizard: CharacterBody3D in tree.get_nodes_in_group(&"players"):
		var away_m: float = wizard.global_position.distance_to(from)
		var remote: RemoteWizard = wizard as RemoteWizard
		if (away_m > within_m or wizard.call(&"is_seated") or wizard.call(&"is_tumbled")
				or (remote != null and (remote.is_away() or remote.is_hanging))):
			continue
		nearest_one = wizard
		within_m = away_m
	return nearest_one

class_name NoiseSystemNode
extends Node
## What enemies can hear (GDD 5.1, CONTRACTS 5.5). Whatever makes a noise tells this from
## where and how far it goes, and everybody in the group noise_listeners who is within that
## hears it, fainter the farther away. Only the host's enemies listen: on a guest's computer
## nothing is told.

signal noise_emitted(origin: Vector3, radius: float, source_tag: StringName)

## Each one is a Node3D with hear_noise(origin: Vector3, loudness: float, source_tag: StringName).
const LISTENERS: StringName = &"noise_listeners"
const DATA: NoiseData = preload("res://data/noise/noise.tres")


## Without a radius there is nothing to hear.
func emit_noise(origin: Vector3, radius: float, source_tag: StringName) -> void:
	if radius <= 0.0 or not multiplayer.is_server():
		return
	noise_emitted.emit(origin, radius, source_tag)
	for node: Node in get_tree().get_nodes_in_group(LISTENERS):
		# From 1 at the source to 0 at the radius.
		var loudness: float = 1.0 - (node as Node3D).global_position.distance_to(origin) / radius
		if loudness > 0.0:
			node.call(&"hear_noise", origin, loudness, source_tag)

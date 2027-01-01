class_name AcousticZone
extends Area3D
## The echo of a roofed place. Godot sends the world's sounds that are inside to the reverb
## bus of the area. A voice is drawn away from its wizard (WizardVoice.sound_from), so no
## area can find it: ArenaVoice asks voice_bus_at with the place of the talker.
## The open air has no zone and no echo.
##
## Tree: AcousticZone (Area3D, acoustic_zone.tscn, in a module) > Shape (CollisionShape3D, box)

enum Place { AISLE, COLD_ROOM, OFFICE }

const GROUP: StringName = &"acoustic_zones"
## Layer 12 (CONTRACTS section 1), which only the sounds of the world look at.
const LAYER: int = 1 << 11
const OPEN_AIR_VOICE_BUS: StringName = &"Voice"
## For a voice on the other side of a shut door, whatever the place.
const MUFFLED_VOICE_BUS: StringName = &"VoiceMuffled"
const REVERB_BUSES: Dictionary[Place, StringName] = {Place.AISLE: &"ReverbAisle",
		Place.COLD_ROOM: &"ReverbCold", Place.OFFICE: &"ReverbOffice"}
const VOICE_BUSES: Dictionary[Place, StringName] = {Place.AISLE: &"VoiceAisle",
		Place.COLD_ROOM: &"VoiceCold", Place.OFFICE: &"VoiceOffice"}
## How much of a sound goes into the echo, from 0 to 1.
const AMOUNTS: Dictionary[Place, float] = {Place.AISLE: 0.4, Place.COLD_ROOM: 0.6,
		Place.OFFICE: 0.25}

@export var place: Place = Place.AISLE

@onready var _shape: CollisionShape3D = $Shape


func _ready() -> void:
	reverb_bus_enabled = true
	reverb_bus_name = REVERB_BUSES[place]
	reverb_bus_amount = AMOUNTS[place]


func holds(point: Vector3) -> bool:
	var half: Vector3 = (_shape.shape as BoxShape3D).size / 2.0
	return AABB(-half, half * 2.0).has_point(_shape.to_local(point))


static func voice_bus_at(tree: SceneTree, point: Vector3) -> StringName:
	var zone: AcousticZone = at(tree, point)
	return VOICE_BUSES[zone.place] if zone != null else OPEN_AIR_VOICE_BUS


## Null in the open air.
static func at(tree: SceneTree, point: Vector3) -> AcousticZone:
	for node: Node in tree.get_nodes_in_group(GROUP):
		var zone: AcousticZone = node as AcousticZone
		if zone.holds(point):
			return zone
	return null

@abstract
class_name SpellEffect
extends Node3D
## What one spell does. Every computer has one of each: the caster's screen marks what
## find returns, the host asks it again and lets it act, and everybody shows it.
##
## Tree: OnlineWorld > SpellSync (Node) > one of these for each spell, with an effect of
##       its own that is never played: it has the shaders ready for the first cast.

@onready var _arena: GreyboxArena = $"../../GreyboxArena"
@onready var _vfx: VfxDirector = $"../../VfxDirector"
@onready var _crew: WizardCrew = $"../../WizardCrew"
@onready var _rescue: RescueSync = $"../../RescueSync"
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")


## What it would hit, what the aim means most first. Empty when there is nothing to cast at.
@abstract func find(caster: CharacterBody3D, aim: Vector3) -> Array[PhysicsBody3D]


## Host only. Returns where it went to, for show.
@abstract func act(caster: CharacterBody3D, aim: Vector3, targets: Array[PhysicsBody3D]) -> Vector3


## friend is the first target when that is a wizard, and null otherwise.
@abstract func show_cast(from: Vector3, to: Vector3, friend: CharacterBody3D) -> void


## The wizards and the loose crates that the caster looks at with nothing in between.
func _in_aim(caster: CharacterBody3D, aim: Vector3, reach_m: float,
		cone_cos: float) -> Array[PhysicsBody3D]:
	var eye: Vector3 = Winch.eye_of(caster)
	var off_aim: Dictionary[PhysicsBody3D, float] = {}
	for node: Node in (get_tree().get_nodes_in_group(&"players")
			+ get_tree().get_nodes_in_group(&"grabbable")):
		var body: PhysicsBody3D = node as PhysicsBody3D
		var middle: Vector3 = AimRing.middle_of(body)
		var way: Vector3 = middle - eye
		var cos_off: float = way.normalized().dot(aim)
		if (body != caster and way.length() <= reach_m and cos_off >= cone_cos
				and (body is CharacterBody3D or WinchAim.is_target(body))
				and WinchAim.is_free(caster.get_world_3d(), eye, middle, body)):
			off_aim[body] = -cos_off
	var found: Array[PhysicsBody3D] = off_aim.keys()
	found.sort_custom(func(one: PhysicsBody3D, other: PhysicsBody3D) -> bool:
		return off_aim[one] < off_aim[other])
	return found


## On its own feet or falling, and not on the winch's hook.
func is_on_its_own(wizard: CharacterBody3D) -> bool:
	return (not SeatController.of(wizard).is_seated()
			and _rescue.fall_of(_crew.slot_of(wizard)) != RescueSync.Fall.HOOKED)

@abstract
class_name SpellEffect
extends Node3D
## What one spell does. Every computer has one of each: the caster's screen marks what
## find returns, the host asks it again and lets it act, and everybody shows it.
##
## Tree: OnlineWorld > SpellSync (Node) > one of these for each spell, with an effect of
##       its own that is never played: it has the shaders ready for the first cast.

const TUMBLE_S: float = 1.4

@onready var _arena: GreyboxArena = $"../../GreyboxArena"
@onready var _vfx: VfxDirector = $"../../VfxDirector"
@onready var _crew: WizardCrew = $"../../WizardCrew"
@onready var _rescue: RescueSync = $"../../RescueSync"
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")


## What it would hit, what the aim means most first. Empty when there is nothing to cast at.
@abstract func find(caster: CharacterBody3D, aim: Vector3) -> Array[PhysicsBody3D]


## What the HUD says when find returned nothing.
func why_nothing() -> StringName:
	return &"spell_no_target"


## Host only. Returns where it went to, for show.
@abstract func act(caster: CharacterBody3D, aim: Vector3, targets: Array[PhysicsBody3D]) -> Vector3


## who is the first target when that is a wizard or an enemy, and null otherwise.
@abstract func show_cast(from: Vector3, to: Vector3, who: CharacterBody3D) -> void


## The wizards, the enemies and the loose crates that the caster looks at with nothing in
## between.
func _in_aim(caster: CharacterBody3D, aim: Vector3, reach_m: float,
		cone_cos: float) -> Array[PhysicsBody3D]:
	var eye: Vector3 = Winch.eye_of(caster)
	var off_aim: Dictionary[PhysicsBody3D, float] = {}
	for node: Node in (get_tree().get_nodes_in_group(&"players")
			+ get_tree().get_nodes_in_group(BaseEnemy.GROUP)
			+ get_tree().get_nodes_in_group(&"grabbable")):
		var body: PhysicsBody3D = node as PhysicsBody3D
		var middle: Vector3 = AimRing.middle_of(body)
		var cos_off: float = _cos_off(eye, aim, body)
		if (body != caster and eye.distance_to(middle) <= reach_m and cos_off >= cone_cos
				and (body is CharacterBody3D or WinchAim.is_target(body))
				and WinchAim.is_free(caster.get_world_3d(), eye, middle, body)):
			off_aim[body] = -cos_off
	var found: Array[PhysicsBody3D] = off_aim.keys()
	found.sort_custom(func(one: PhysicsBody3D, other: PhysicsBody3D) -> bool:
		return off_aim[one] < off_aim[other])
	return found


## 1 for what is right in the middle of the aim.
func _cos_off(eye: Vector3, aim: Vector3, body: PhysicsBody3D) -> float:
	return (AimRing.middle_of(body) - eye).normalized().dot(aim)


## Host only. That wizard or enemy flies off at this speed and falls over, and what a wizard
## had in hands flies off too.
static func knock_over(who: CharacterBody3D, launch: Vector3) -> void:
	if who is BaseEnemy:
		(who as BaseEnemy).knock_over(launch)
		return
	CarryHands.of(who).release_held(launch)
	who.call(&"trigger_tumble", launch, TUMBLE_S, true)


## On its own feet or falling, and not on the winch's hook, as an enemy always is.
func is_on_its_own(who: CharacterBody3D) -> bool:
	return who is BaseEnemy or (not SeatController.of(who).is_seated()
			and _rescue.fall_of(_crew.slot_of(who)) != RescueSync.Fall.HOOKED)

class_name ChaoticMagnet
extends SpellEffect
## Ímã Caótico: every loose metal thing around the caster, wherever they look, races to
## the place where they cast it. Loot lands softly, though it still breaks on what it hits
## on the way. Whatever else is metal comes at full speed and knocks over whoever is there.

const FIELD: PackedScene = preload("res://scenes/vfx/spell_magnet_field.tscn")
const REACH_M: float = 10.0
## Over the caster's feet. What is pulled flies there instead of scraping the ground.
const HEIGHT: Vector3 = Vector3(0.0, 0.9, 0.0)
const LOOT_SPEED: float = 9.0
const HEAVY_SPEED: float = 14.0
## Slower than this it only bumps into a wizard or an enemy.
const KNOCK_SPEED: float = 5.0
const KNOCK_LIFT: Vector3 = Vector3(0.0, 3.0, 0.0)
## This close the pieces of a pile hit each other, which would break them.
const SOFT_M: float = 3.0

## Host only.
var _pulls: Dictionary[RigidBody3D, MagnetPull] = {}

@onready var _winch: Winch = $"../../Broom/Winch"


func find(caster: CharacterBody3D, aim: Vector3) -> Array[PhysicsBody3D]:
	var eye: Vector3 = Winch.eye_of(caster)
	var found: Array[PhysicsBody3D] = _metal_around(caster.global_position + HEIGHT)
	found.sort_custom(func(one: PhysicsBody3D, other: PhysicsBody3D) -> bool:
		return _cos_off(eye, aim, one) > _cos_off(eye, aim, other))
	return found


func why_nothing() -> StringName:
	return &"spell_no_metal"


func act(caster: CharacterBody3D, _aim: Vector3, targets: Array[PhysicsBody3D]) -> Vector3:
	for body: RigidBody3D in targets:
		_pulls[body] = MagnetPull.new(body, caster.global_position + HEIGHT,
				LOOT_SPEED if body is LootItem else HEAVY_SPEED)
	return caster.global_position


func show_cast(from: Vector3, _to: Vector3, _who: CharacterBody3D) -> void:
	_audio.play_at(&"spell_magnet", from + HEIGHT)
	(_vfx.spawn(FIELD, from) as SpellMagnetField).pull_in(_metal_around(from + HEIGHT), REACH_M)


func _physics_process(delta: float) -> void:
	for body: RigidBody3D in _pulls.keys():
		var pull: MagnetPull = _pulls[body]
		var in_the_way: CharacterBody3D = null
		if not body is LootItem and pull.velocity.length() > KNOCK_SPEED:
			in_the_way = pull.who_is_ahead(delta)
		if in_the_way != null and is_on_its_own(in_the_way):
			knock_over(in_the_way, pull.velocity + KNOCK_LIFT)
			_pulls.erase(body)
		elif not pull.run(delta):
			_pulls.erase(body)
		elif body is LootItem and pull.left_m() < SOFT_M:
			(body as LootItem).soften()


## What hangs on the hook stays: it would drag the broom along.
func _metal_around(center: Vector3) -> Array[PhysicsBody3D]:
	return WinchAim.bodies_within(get_world_3d(), center, REACH_M,
			SharedCrate.METAL_LAYER_BIT).filter(func(body: PhysicsBody3D) -> bool:
		return (body is RigidBody3D and body != _winch.get_load()
				and center.distance_to(body.global_position) > MagnetPull.ARRIVED_M
				and WinchAim.is_free(get_world_3d(), center, body.global_position, body,
						WinchAim.WALL_LAYER_BIT)))

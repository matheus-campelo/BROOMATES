class_name TelekineticPush
extends SpellEffect
## Empurrão Telecinético: everybody on foot and every loose crate in front of the caster
## flies off along the aim, and whoever carried something loses it that way too.

const WAVE: PackedScene = preload("res://scenes/vfx/spell_push_wave.tscn")
const REACH_M: float = 7.0
## Wide: it is a wave, not a shot.
const CONE_COS: float = 0.8
const SPEED: float = 10.0
## What keeps a friend in the air for long enough to clear a gap.
const LIFT: Vector3 = Vector3(0.0, 0.5, 0.0)
const HEAVY_SHARE: float = 0.6
const TUMBLE_S: float = 1.4


func find(caster: CharacterBody3D, aim: Vector3) -> Array[PhysicsBody3D]:
	return _in_aim(caster, aim, REACH_M, CONE_COS).filter(func(body: PhysicsBody3D) -> bool:
		if body is CharacterBody3D:
			return is_on_its_own(body as CharacterBody3D)
		return not (body is Grimoire and (body as Grimoire).is_adrift()))


func act(caster: CharacterBody3D, aim: Vector3, targets: Array[PhysicsBody3D]) -> Vector3:
	var launch: Vector3 = (aim + LIFT).normalized() * SPEED
	for body: PhysicsBody3D in targets:
		if body is CharacterBody3D:
			CarryHands.of(body).release_held(launch)
			body.call(&"trigger_tumble", launch, TUMBLE_S, true)
		else:
			var crate: RigidBody3D = body as RigidBody3D
			crate.sleeping = false
			crate.linear_velocity = launch * (
					HEAVY_SHARE if bool(crate.get_meta(&"heavy", false)) else 1.0)
	return caster.global_position + aim


func show_cast(from: Vector3, to: Vector3, _friend: CharacterBody3D) -> void:
	_audio.play_at(&"spell_push", from + Vector3.UP)
	(_vfx.spawn(WAVE, from + Vector3.UP) as SpellPushWave).sweep(to - from, REACH_M)

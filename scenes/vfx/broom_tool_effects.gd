class_name BroomToolEffects
extends RefCounted
## What the broom's winch, crane, horn and basket look like at work, with the effects
## that VfxDirector already has.


static func bind(broom: Broom, vfx: VfxDirector) -> void:
	var winch: Winch = broom.get_winch()
	winch.fired.connect(func() -> void:
		vfx.play_dust_at(winch.get_muzzle_position(), 0.5))
	winch.caught.connect(func() -> void:
		vfx.play_ring_glow_at(winch.get_hook_position(), 0.8))
	winch.let_go.connect(func() -> void:
		vfx.play_dust_at(winch.get_hook_position(), 0.6))
	broom.get_crane().locked.connect(func() -> void:
		vfx.play_ring_glow_at(broom.global_position, 1.2))
	broom.get_horn().blown.connect(func() -> void:
		vfx.play_ring_glow_at(broom.get_horn().global_position, 1.6))
	broom.get_cargo().cargo_slid.connect(func(held: bool) -> void:
		var basket: Vector3 = (broom.get_node(^"CargoAnchor") as Node3D).global_position
		if held:
			vfx.play_ring_glow_at(basket, 0.9)
		else:
			vfx.play_crate_impact_at(basket))

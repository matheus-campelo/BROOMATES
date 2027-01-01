class_name BroomToolEffects
extends RefCounted
## What the broom's winch, crane, horn and basket look like at work.

const BURST: PackedScene = preload("res://scenes/vfx/cargo_burst.tscn")

var _last_spill: int = -1
var _falling: Dictionary[int, bool] = {}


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
	var basket: BroomToolEffects = BroomToolEffects.new()
	var anchor: Marker3D = broom.get_node(^"CargoAnchor")
	var cargo: BroomCargo = broom.get_cargo()
	cargo.cargo_deposited.connect(func(body: RigidBody3D, _kg: float) -> void:
		basket._falling.erase(body.get_instance_id())
		basket._burst(vfx, anchor, CargoBurst.Action.STOW))
	cargo.cargo_retrieved.connect(func(body: RigidBody3D, _kg: float) -> void:
		if not basket._falling.erase(body.get_instance_id()):
			basket._burst(vfx, anchor, CargoBurst.Action.TAKE))
	cargo.cargo_spilled.connect(func(_body: RigidBody3D) -> void:
		# spill_all sends one signal per body, all on the same tick.
		if basket._last_spill != Engine.get_physics_frames():
			basket._last_spill = Engine.get_physics_frames()
			basket._burst(vfx, anchor, CargoBurst.Action.SPILL))
	cargo.cargo_slid.connect(func(held: bool) -> void:
		if held:
			vfx.play_ring_glow_at(anchor.global_position, 0.9)
		elif not broom.multiplayer.is_server():
			basket._burst(vfx, anchor, CargoBurst.Action.SPILL))
	broom.hard_landing.connect(func(_speed: float) -> void:
		# Guests hear the landing, not cargo_spilled. Once anchored, show_load
		# would otherwise play a retrieval for each item that fell out.
		if not broom.multiplayer.is_server() and cargo.get_count() > 0:
			for item: CargoItem in cargo.get_items():
				basket._falling[item.body.get_instance_id()] = true
			basket._burst(vfx, anchor, CargoBurst.Action.SPILL))


func _burst(vfx: VfxDirector, anchor: Marker3D, action: CargoBurst.Action) -> void:
	(vfx.spawn(BURST, anchor.global_position) as CargoBurst).scatter(action)

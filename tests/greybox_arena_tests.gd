class_name GreyboxArenaTests
extends RefCounted
## Suite da arena greybox do M0.4, chamada por `tests/run_tests.gd`.
## Cobre spawn, shapes corretas, limites/muros, abismo com retorno
## seguro (mago e prop), anéis de teste e rede fora dos limites.

var passed: int = 0
var failed: int = 0

var _tree: SceneTree = null
var _returned: Array[Node3D] = []
var _rings_seen: Array[int] = []


func run(tree: SceneTree, world: Node3D) -> void:
	_tree = tree
	var arena: GreyboxArena = world.get_node_or_null(^"GreyboxArena") as GreyboxArena
	_assert_true(arena != null, "GreyboxArena exists with GreyboxArena script")
	if arena == null:
		return
	arena.body_returned.connect(_on_body_returned)
	arena.ring_passed.connect(_on_ring_passed)

	_test_spawns(world, arena)
	_test_shapes(world)
	_test_bounds_and_walls(world, arena)
	_test_rings(world, arena)
	_test_second_wizard(world, arena)
	_test_signs(world)
	await _test_abyss_returns_wizard(world, arena)
	await _test_abyss_returns_prop(world, arena)
	await _test_out_of_bounds_returns_wizard(world, arena)


func _test_spawns(world: Node3D, arena: GreyboxArena) -> void:
	var p1: Vector3 = arena.get_spawn_point(0)
	var p2: Vector3 = arena.get_spawn_point(1)
	_assert_true(p1.distance_to(p2) > 2.0, "SpawnPointP1/P2 are distinct local spawns")
	_assert_true(absf(p1.y) < 1.0 and absf(p2.y) < 1.0, "Player spawns sit on the arena floor")
	var broom: Vector3 = arena.get_broom_spawn_point()
	var pad: Node3D = world.get_node_or_null(^"GreyboxArena/LandingPad") as Node3D
	_assert_true(pad != null, "LandingPad exists for the future broom (M0.3)")
	if pad != null:
		var flat: Vector2 = Vector2(broom.x - pad.global_position.x, broom.z - pad.global_position.z)
		_assert_true(flat.length() < 0.5, "BroomSpawnPoint is centered on the landing pad")
		_assert_true(broom.y > pad.global_position.y, "BroomSpawnPoint hovers above the pad")
	var broom_node: Broom = world.get_node_or_null(^"Broom") as Broom
	_assert_true(broom_node != null, "Broom instance exists in game_world (broom.tscn)")
	if broom_node != null:
		var broom_flat: Vector2 = Vector2(broom_node.global_position.x - broom.x,
			broom_node.global_position.z - broom.z)
		_assert_true(broom_flat.length() < 0.5, "Broom spawns at BroomSpawnPoint (XZ)")
		_assert_true(absf(broom_node.global_position.y - broom.y) < 1.0,
			"Broom spawns at BroomSpawnPoint height (hover/settle)")
	var wizard: WizardPlayer = world.get_node_or_null(^"WizardPlayer") as WizardPlayer
	if wizard != null:
		var offset: Vector2 = Vector2(wizard.global_position.x - p1.x, wizard.global_position.z - p1.z)
		_assert_true(offset.length() < 0.5, "WizardPlayer starts at SpawnPointP1")


func _test_shapes(world: Node3D) -> void:
	var barrel: CollisionShape3D = world.get_node_or_null(
		^"ReferenceBarrel/CollisionShape3D") as CollisionShape3D
	_assert_true(
		barrel != null and barrel.shape is CylinderShape3D,
		"ReferenceBarrel uses CylinderShape3D (M0.1 reminder)")
	var ball: CollisionShape3D = world.get_node_or_null(
		^"ReferenceBall/CollisionShape3D") as CollisionShape3D
	_assert_true(
		ball != null and ball.shape is SphereShape3D,
		"ReferenceBall uses SphereShape3D (M0.1 reminder)")
	var cluster: CollisionShape3D = world.get_node_or_null(
		^"GreyboxArena/Obstacles/BarrelA/CollisionShape3D") as CollisionShape3D
	_assert_true(
		cluster != null and cluster.shape is CylinderShape3D,
		"Arena barrels use CylinderShape3D")
	var ball_obstacle: CollisionShape3D = world.get_node_or_null(
		^"GreyboxArena/Obstacles/BallObstacle/CollisionShape3D") as CollisionShape3D
	_assert_true(
		ball_obstacle != null and ball_obstacle.shape is SphereShape3D,
		"Arena ball obstacle uses SphereShape3D")


func _test_bounds_and_walls(world: Node3D, arena: GreyboxArena) -> void:
	_assert_true(arena.is_position_inside_bounds(Vector3.ZERO), "Origin is inside arena bounds")
	_assert_true(
		not arena.is_position_inside_bounds(Vector3(0.0, -20.0, 0.0)),
		"Deep fall is outside arena bounds")
	_assert_true(
		not arena.is_position_inside_bounds(Vector3(40.0, 1.0, 0.0)),
		"Far X is outside arena bounds")
	for wall_name: StringName in [&"WallNorth", &"WallSouth", &"WallWest", &"WallEast"]:
		var wall: StaticBody3D = world.get_node_or_null(
			NodePath("GreyboxArena/PerimeterWalls/" + String(wall_name))) as StaticBody3D
		_assert_true(wall != null and wall.collision_layer == 1, "%s on world_static layer" % wall_name)
	# Raio para o norte bate no muro; raio para baixo no abismo nao acha piso.
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var north: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(
		Vector3(0.0, 1.0, 0.0), Vector3(0.0, 1.0, -25.0), 1))
	_assert_true(not north.is_empty(), "Ray north hits perimeter wall")
	var center_floor: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(
		Vector3(0.0, 3.0, 0.0), Vector3(0.0, -1.0, 0.0), 1))
	_assert_true(not center_floor.is_empty(), "Ray down at center hits arena floor")
	var abyss_floor: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(
		Vector3(15.0, 3.0, 14.0), Vector3(15.0, -1.0, 14.0), 1))
	_assert_true(abyss_floor.is_empty(), "Abyss pit is open (no floor above return zone)")


func _test_rings(world: Node3D, arena: GreyboxArena) -> void:
	_assert_true(arena.get_ring_count() == 3, "Three test rings for broom flight (M0.3)")
	var ring: Area3D = world.get_node_or_null(^"GreyboxArena/TestRings/TestRing1") as Area3D
	var wizard: WizardPlayer = world.get_node_or_null(^"WizardPlayer") as WizardPlayer
	_assert_true(ring != null and ring.collision_mask == 6, "TestRing detects player+broom layers")
	if ring != null and wizard != null:
		ring.body_entered.emit(wizard)
		_assert_true(arena.get_passed_ring_count() == 1, "Ring pass is recorded once")
		_assert_true(_rings_seen == [0], "ring_passed signal emitted with ring index")


func _test_second_wizard(world: Node3D, arena: GreyboxArena) -> void:
	var p1_wizard: WizardPlayer = world.get_node_or_null(^"WizardPlayer") as WizardPlayer
	var p2_wizard: WizardPlayer = world.get_node_or_null(^"WizardPlayerP2") as WizardPlayer
	_assert_true(p2_wizard != null, "WizardPlayerP2 exists for the 2-player gate")
	if p1_wizard == null or p2_wizard == null:
		return
	_assert_true(p2_wizard.is_in_group(&"players"), "WizardPlayerP2 is in group players")
	_assert_true(not p2_wizard.accepts_local_input, "P2 avatar does not read local input")
	_assert_true(p1_wizard.accepts_local_input, "P1 avatar reads local input")
	var p2_spawn: Vector3 = arena.get_spawn_point(1)
	var offset: Vector2 = Vector2(
		p2_wizard.global_position.x - p2_spawn.x, p2_wizard.global_position.z - p2_spawn.z)
	_assert_true(offset.length() < 0.5, "WizardPlayerP2 starts at SpawnPointP2")
	var p2_cam: Camera3D = p2_wizard.get_node_or_null(
		^"CameraRig/SpringArm3D/Camera3D") as Camera3D
	_assert_true(p2_cam != null and not p2_cam.current, "P2 camera is not current (shared screen)")
	var p2_hud: CanvasLayer = p2_wizard.get_node_or_null(^"PlayerHud") as CanvasLayer
	_assert_true(p2_hud != null and not p2_hud.visible, "P2 HUD is hidden")
	var p1_shape: CollisionShape3D = p1_wizard.get_node_or_null(^"CollisionShape3D") as CollisionShape3D
	var p2_shape: CollisionShape3D = p2_wizard.get_node_or_null(^"CollisionShape3D") as CollisionShape3D
	_assert_true(
		p1_shape != null and p2_shape != null and p1_shape.shape != p2_shape.shape,
		"Each wizard owns its capsule shape (crouch does not shrink the other)")
	if p1_shape != null and p2_shape != null:
		var p1_capsule: CapsuleShape3D = p1_shape.shape as CapsuleShape3D
		var p2_capsule: CapsuleShape3D = p2_shape.shape as CapsuleShape3D
		var original: float = p1_capsule.height
		p1_capsule.height = 1.05
		_assert_true(p2_capsule.height > 1.4, "Crouching P1 capsule leaves P2 capsule standing")
		p1_capsule.height = original


func _test_signs(world: Node3D) -> void:
	for sign_name: StringName in [&"SignTakeoff", &"SignRings", &"SignAbyss", &"SignTumble"]:
		var label: Label3D = world.get_node_or_null(
			NodePath("GreyboxArena/" + String(sign_name) + "/Label3D")) as Label3D
		_assert_true(
			label != null and label.text.length() > 3,
			"Diegetic sign %s has instructions" % sign_name)


func _test_abyss_returns_wizard(world: Node3D, arena: GreyboxArena) -> void:
	var wizard: WizardPlayer = world.get_node_or_null(^"WizardPlayer") as WizardPlayer
	if wizard == null:
		return
	_returned.clear()
	wizard.global_position = Vector3(15.0, -2.0, 14.0)
	wizard.velocity = Vector3(0.0, -5.0, 0.0)
	for _i: int in 30:
		await _tree.physics_frame
		if _returned.has(wizard):
			break
	_assert_true(_returned.has(wizard), "Abyss return zone returns the wizard")
	var p2: Vector3 = arena.get_spawn_point(1)
	var offset: Vector2 = Vector2(wizard.global_position.x - p2.x, wizard.global_position.z - p2.z)
	# P2 ocupa o spawn: retorno desloca 1.1m p/ nao lancar o mago (depenetração).
	_assert_true(offset.length() < 1.6, "Wizard returns to nearest spawn (P2 side, offset if occupied)")
	_assert_true(wizard.global_position.y > -1.0, "Wizard is back above the arena floor")


func _test_abyss_returns_prop(world: Node3D, arena: GreyboxArena) -> void:
	var box: RigidBody3D = world.get_node_or_null(^"TestLightBox") as RigidBody3D
	if box == null:
		return
	_returned.clear()
	box.freeze = false
	box.sleeping = false
	box.global_position = Vector3(15.0, -2.0, 14.0)
	box.linear_velocity = Vector3(0.0, -5.0, 0.0)
	for _i: int in 30:
		await _tree.physics_frame
		if _returned.has(box):
			break
	_assert_true(_returned.has(box), "Abyss return zone returns a dropped prop")
	var target: Vector3 = arena.get_prop_return_point()
	var offset: Vector2 = Vector2(box.global_position.x - target.x, box.global_position.z - target.z)
	_assert_true(offset.length() < 1.5, "Prop returns to PropReturnPoint at the pit rim")


func _test_out_of_bounds_returns_wizard(world: Node3D, _arena: GreyboxArena) -> void:
	var wizard: WizardPlayer = world.get_node_or_null(^"WizardPlayer") as WizardPlayer
	if wizard == null:
		return
	_returned.clear()
	wizard.global_position = Vector3(0.0, -20.0, 0.0)
	wizard.velocity = Vector3.ZERO
	for _i: int in 30:
		await _tree.physics_frame
		if _returned.has(wizard):
			break
	_assert_true(_returned.has(wizard), "Out-of-bounds safety net returns the wizard")
	_assert_true(wizard.global_position.y > -1.0, "Wizard recovered from the void")


func _on_body_returned(body: Node3D, _return_point: Vector3) -> void:
	_returned.append(body)


func _on_ring_passed(ring_index: int, _body: Node3D) -> void:
	_rings_seen.append(ring_index)


func _assert_true(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("PASS: %s" % label)
	else:
		failed += 1
		push_error("FAIL: %s" % label)

class_name SceneUiContractTests
extends RefCounted
## Contratos de UI da cena (tema/fonte/titulo do HUD, faixa do objetivo
## fora do titulo, rotulos dos aneis/objetivo, texto das placas da arena
## dentro da tabua e sem nada na frente) e da cena exportada
## (camera do P2 desligada, nome do P2), chamados por
## tests/run_tests.gd no grupo contracts+camera.

const SIGNS: Array[String] = ["SignTakeoff", "SignRings", "SignAbyss", "SignTumble"]

var passed: int = 0
var failed: int = 0


func run(world: Node3D) -> void:
	_test_ring_sequence_labels(world)
	_test_signs_fit_their_boards(world)
	_test_signs_have_a_clear_front(world)
	_test_hud_theme(world)
	_test_objective_keeps_off_the_title(world)
	_test_second_player_survives_export(world.scene_file_path)


func _test_hud_theme(world: Node3D) -> void:
	var hud: PlayerHud = world.get_node_or_null(
		^"WizardPlayer/PlayerHud") as PlayerHud
	_assert(hud != null, "PlayerHud exists for theme test")
	if hud == null:
		return
	var root_control: Control = hud.get_node_or_null(^"RootControl") as Control
	_assert(root_control != null and root_control.theme != null,
		"HUD RootControl carries its own Theme (HudTheme)")
	if root_control != null and root_control.theme != null:
		var font: Font = root_control.theme.default_font
		_assert(font is SystemFont
			and (font as SystemFont).allow_system_fallback
			and (font as SystemFont).font_names.size() >= 3,
			"HUD font is system display stack with fallback")
	_assert(hud.get_title_text() == "BROOMMATES",
		"HUD shows BROOMMATES title")


func _test_ring_sequence_labels(world: Node3D) -> void:
	for i: int in [1, 2, 3]:
		var label: Label3D = world.get_node_or_null(NodePath(
			"GreyboxArena/TestRings/TestRing%d/OrderLabel" % i)) as Label3D
		_assert(label != null and label.text == str(i),
			"TestRing%d shows order label %d" % [i, i])
	var counter: Label3D = world.get_node_or_null(
		^"GreyboxArena/RingCounter") as Label3D
	_assert(counter != null and counter.text.begins_with("ENTREGA:"),
		"RingCounter starts as objective counter (ENTREGA)")


# New players learn the arena from its signs, so no text may leave its board. In the
# tree MeshMerge joins the boards, so they are read from the scene as it was saved.
func _test_signs_fit_their_boards(world: Node3D) -> void:
	const MARGIN_M: float = 0.05
	var saved: Node = (load(world.scene_file_path) as PackedScene).instantiate()
	for sign_name: String in SIGNS:
		var sign_path: String = "GreyboxArena/" + sign_name
		var model: SignBoard = saved.get_node(sign_path + "/Board") as SignBoard
		var board: Rect2 = Rect2(Vector2(model.position.x, model.position.y) - model.size * 0.5, model.size)
		var text: Rect2 = _front_face(world.get_node(sign_path + "/Label3D") as VisualInstance3D)
		_assert(text.has_area() and board.grow(-MARGIN_M).encloses(text),
			"%s: text %s fits its board %s" % [sign_name, text.size, board.size])
	saved.free()


# Bug: the ramp hid the abyss sign and an arch pillar hid the rings sign.
func _test_signs_have_a_clear_front(world: Node3D) -> void:
	const READER: Vector3 = Vector3(0.0, 0.6, 3.5)
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for sign_name: String in SIGNS:
		var board: Node3D = world.get_node("GreyboxArena/" + sign_name) as Node3D
		var label: Label3D = board.get_node(^"Label3D") as Label3D
		var text: Rect2 = _front_face(label)
		var blocked_by: Array[String] = []
		for corner: Vector2 in [text.position, text.end,
				Vector2(text.position.x, text.end.y), Vector2(text.end.x, text.position.y)]:
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(
				board.to_global(READER),
				board.to_global(Vector3(corner.x, corner.y, label.position.z)), 1))
			if not hit.is_empty():
				blocked_by.append(String((hit["collider"] as Node).name))
		_assert(blocked_by.is_empty(),
			"%s: nothing stands between the reader and the text %s" % [sign_name, blocked_by])


# Bug: the final score covered half of the game name in a 1280 px window.
func _test_objective_keeps_off_the_title(world: Node3D) -> void:
	const FINAL: String = "ENTREGA COMPLETA! 340 pts · anéis 300 · carga +0 · penalidade −0"
	var hud: PlayerHud = world.get_node(^"WizardPlayer/PlayerHud") as PlayerHud
	var root_control: Control = hud.get_node(^"RootControl") as Control
	var title: Control = root_control.get_node(^"TitleLabel") as Control
	var banner: Control = root_control.get_node(^"ObjectiveLabel") as Control
	hud.set_objective(FINAL)
	for width: float in [1920.0, 1366.0, 1280.0]:
		root_control.size = Vector2(width, width * 9.0 / 16.0)
		_assert(banner.size.x > 100.0 and not banner.get_rect().intersects(title.get_rect()),
			"%d px window: final score %s clear of the title %s"
			% [width, banner.get_rect(), title.get_rect()])


# Bug: the exported game showed P2's camera to P1. An export saves each scene
# again, and changes to nodes inside an instance (P2's camera and name) are only
# kept when the scene marks that instance as editable.
func _test_second_player_survives_export(scene_path: String) -> void:
	var opened: Node = (load(scene_path) as PackedScene).instantiate(
		PackedScene.GEN_EDIT_STATE_INSTANCE)
	var saved_again: PackedScene = PackedScene.new()
	saved_again.pack(opened)
	opened.free()
	var exported: Node = saved_again.instantiate()
	var camera: Camera3D = exported.get_node(
		^"WizardPlayerP2/CameraRig/SpringArm3D/Camera3D") as Camera3D
	var label: Label3D = exported.get_node(^"WizardPlayerP2/NameLabel") as Label3D
	_assert(not camera.current, "exported scene leaves the view to P1's camera")
	_assert(label.text == "Aprendiz 2", "exported scene keeps P2's name (%s)" % label.text)
	exported.free()


static func _front_face(node: VisualInstance3D) -> Rect2:
	var box: AABB = node.transform * node.get_aabb()
	return Rect2(box.position.x, box.position.y, box.size.x, box.size.y)


func _assert(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("PASS: %s" % label)
	else:
		failed += 1
		push_error("FAIL: %s" % label)

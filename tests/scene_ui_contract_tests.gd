class_name SceneUiContractTests
extends RefCounted
## Contratos de UI da cena (tema/fonte/titulo do HUD + rotulos dos
## aneis/objetivo), chamados por tests/run_tests.gd no grupo
## contracts+camera. Extraido do runner na Onda 2 (limpeza de testes)
## p/ manter todo script <= 250 linhas; asserts identicos aos que
## viviam no runner.

var passed: int = 0
var failed: int = 0


func run(world: Node3D) -> void:
	_test_ring_sequence_labels(world)
	_test_signs_fit_their_boards(world)
	_test_hud_theme(world)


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


# New players learn the arena from its signs, so no text may leave its board.
func _test_signs_fit_their_boards(world: Node3D) -> void:
	const MARGIN_M: float = 0.05
	for sign_name: String in ["SignTakeoff", "SignRings", "SignAbyss", "SignTumble"]:
		var sign_path: String = "GreyboxArena/" + sign_name
		var board: Rect2 = _front_face(world.get_node(sign_path + "/PanelMesh") as VisualInstance3D)
		var text: Rect2 = _front_face(world.get_node(sign_path + "/Label3D") as VisualInstance3D)
		_assert(text.has_area() and board.grow(-MARGIN_M).encloses(text),
			"%s: text %s fits its board %s" % [sign_name, text.size, board.size])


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

class_name Grimoire
extends SharedCrate
## The group's book of spells, carried, thrown, stowed and hoisted like any crate. It
## opens for whoever reads it (CarryHands) and at an altar that it is copying. What is
## written and what becomes of it after a fall come from GrimoireSync.
##
## Tree: Grimoire (RigidBody3D, layers grabbable_loot and winch_target, groups grabbable
##       and grimoire)
##       |- CollisionShape3D, HookPoint (Marker3D), Halo (MeshInstance3D)
##       |- Halves (Node3D) > Left and Right (Node3D, hinged at the spine), each with
##       |  Cover, Paper (MeshInstance3D), Corners (MultiMeshInstance3D) and Page (Label3D);
##       |  on the Left, Emblem and EmblemRing (MeshInstance3D)
##       '- Rescue (Node3D) > Balloon, Knot, Rope, Beacon (MeshInstance3D),
##          Lamp (OmniLight3D), Clock (Label3D)

const GROUP: StringName = &"grimoire"
## Seconds that show_drift takes besides the ones left.
const SAFE: float = -1.0
const LOST: float = 0.0
const LAYERS: int = 8 | 256
const OPEN_S: float = 0.32
## Closed, the spine is this far from the middle.
const HALF_COVER_M: float = 0.25
## Label3D drops a line that is empty or has only spaces. A word joiner is neither, and
## shows nothing.
const GAP: String = "\n\u2060\n"
const BLANK_LEFT: String = "Em branco"
const BLANK_RIGHT: String = "Segure o livro\nperto de um altar\naceso por 3 s."

var is_read: bool = false:
	set(value):
		is_read = value
		_turn_cover()
var is_copying: bool = false:
	set(value):
		is_copying = value
		_turn_cover()

## What the group can still cast, which SpellSync knows. A spell that it has not counted
## yet has as many charges as copies.
var charges_left: Dictionary[SpellData, int] = {}:
	set(value):
		charges_left = value
		write(_book)

var _book: Array[SpellData] = []
var _is_open: bool = false
var _turning: Tween = null

@onready var _economy: EconomyManagerNode = get_node(^"/root/EconomyManager")
@onready var _closed_model: Node3D = $ClosedModel
@onready var _halves: Node3D = $Halves
@onready var _left: Node3D = $Halves/Left
@onready var _left_page: Label3D = $Halves/Left/Page
@onready var _right_page: Label3D = $Halves/Right/Page
@onready var _rescue: Node3D = $Rescue
@onready var _balloon: Node3D = $Rescue/Balloon
@onready var _clock: Label3D = $Rescue/Clock


func _ready() -> void:
	_closed_model.visible = true
	_halves.visible = false


func write(book: Array[SpellData]) -> void:
	_book = book
	if book.is_empty():
		_left_page.text = BLANK_LEFT
		_right_page.text = BLANK_RIGHT
		return
	var values: Array[int] = _economy.page_values(book)
	var copies: Dictionary[SpellData, int] = {}
	var worth: Dictionary[SpellData, int] = {}
	for index: int in book.size():
		copies[book[index]] = copies.get(book[index], 0) + 1
		worth[book[index]] = worth.get(book[index], 0) + values[index]
	var lines: PackedStringArray = []
	for spell: SpellData in copies:
		var charges: int = charges_left.get(spell, copies[spell])
		lines.append("%s\n%d %s · %d moedas" % [spell.display_name, charges,
				"carga" if charges == 1 else "cargas", worth[spell]])
	_left_page.text = GAP.join(lines)
	_right_page.text = "%s%sVale %d moedas\nna Guilda" % [_synergy_words(book), GAP,
			_economy.sale_value(book)]


## In the order copied. A lost book has none.
func get_pages() -> Array[SpellData]:
	return _book if visible else []


func copies_of(spell: SpellData) -> int:
	return get_pages().count(spell)


## SAFE, LOST or the seconds left to rescue it.
func show_drift(seconds_left: float) -> void:
	_rescue.visible = seconds_left > LOST
	var whole: int = ceili(seconds_left)
	_clock.text = "%d:%02d" % [whole / 60, whole % 60]
	_balloon.rotation.z = 0.08 * sin(seconds_left * 1.7)
	if visible != (seconds_left == LOST):
		return
	visible = not visible
	collision_layer = LAYERS if visible else 0
	if visible:
		add_to_group(&"grabbable")
	else:
		remove_from_group(&"grabbable")


func is_adrift() -> bool:
	return _rescue.visible


func get_balloon_position() -> Vector3:
	return _balloon.global_position


func _synergy_words(book: Array[SpellData]) -> String:
	var synergy: float = _economy.synergy_of(book)
	var combo: String = "Tomo Comum"
	if synergy == EconomyManagerNode.DATA.pure_edition:
		combo = "Edição Pura"
	elif synergy == EconomyManagerNode.DATA.anomalous_fusion:
		combo = "Fusão Anômala"
	return "%s\n×%s" % [combo, ("%.2f" % synergy).replace(".", ",")]


## Open it lies centred on its spine, closed on its cover.
func _turn_cover() -> void:
	var opens: bool = is_read or is_copying
	if opens == _is_open:
		return
	_is_open = opens
	if _turning != null:
		_turning.kill()
	_closed_model.visible = not opens
	if opens:
		_halves.visible = true
	_left_page.visible = true
	_right_page.visible = true
	_turning = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(
			Tween.EASE_OUT)
	_turning.tween_property(_left, ^"rotation:z", 0.0 if opens else -PI, OPEN_S)
	_turning.tween_property(_halves, ^"position:x", 0.0 if opens else -HALF_COVER_M, OPEN_S)
	if not opens:
		_turning.chain().tween_callback(func() -> void:
			_left_page.hide()
			_right_page.hide()
			_halves.hide()
			_closed_model.show())

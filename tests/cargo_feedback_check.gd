extends SceneTree # seconds: 6 # green: ^CARGO FEEDBACK PASS$
## Issues 98 and 96: a whole load spilling reads once, and the loss says it is money.

const BROOM: PackedScene = preload("res://scenes/vehicles/broom.tscn")
const CRATE: PackedScene = preload("res://scenes/objects/shared_crate.tscn")
const LOSS: PackedScene = preload("res://scenes/vfx/lost_value.tscn")

var _vfx: VfxDirector
var _anchor: Marker3D
var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var broom: Broom = BROOM.instantiate() as Broom
	var first: SharedCrate = CRATE.instantiate() as SharedCrate
	var second: SharedCrate = CRATE.instantiate() as SharedCrate
	_vfx = VfxDirector.new()
	root.add_child(_vfx)
	root.add_child(broom)
	root.add_child(first)
	root.add_child(second)
	BroomToolEffects.bind(broom, _vfx)
	var cargo: BroomCargo = broom.get_cargo()
	_anchor = broom.get_node(^"CargoAnchor")
	broom.engage_anchor()
	var before: int = _vfx.get_child_count()
	cargo.deposit(first, _anchor.global_position)
	_expect_one(before, "deposit")
	before = _vfx.get_child_count()
	cargo.retrieve()
	_expect_one(before, "retrieve")
	before = _vfx.get_child_count()
	cargo.show_load([first], [0.0])
	cargo.show_load([first], [0.0])
	_expect_one(before, "same load shown twice on a guest")
	before = _vfx.get_child_count()
	cargo.show_load([], [])
	_expect_one(before, "guest sees retrieval")
	cargo.deposit(first, _anchor.global_position)
	cargo.deposit(second, _anchor.global_position)
	before = _vfx.get_child_count()
	cargo.spill_all(Vector3.ZERO)
	_expect_one(before, "spill both crates")
	var loss: LostValue = _vfx.spawn(LOSS, first.global_position) as LostValue
	loss.show_coins(90)
	var coins: Label3D = loss.get_node(^"Coins")
	if coins.text != "−90$" or not coins.is_visible_in_tree():
		_failed = true
		printerr("expected a visible −90$, got ", coins.text)
	if _failed:
		quit(1)
	else:
		print("CARGO FEEDBACK PASS")
		root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)


func _expect_one(before: int, action: String) -> void:
	var count: int = _vfx.get_child_count() - before
	var burst: Node3D = _vfx.get_child(-1) as Node3D
	if count != 1 or not burst.is_visible_in_tree() or not burst.global_position.is_equal_approx(
			_anchor.global_position) or not burst.get_node_or_null(^"Flecks") is VfxSwarm:
		_failed = true
		printerr("%s: expected one burst at the basket, saw %d effects at %s" % [
				action, count, burst.global_position])

class_name RemoteWizard
extends CharacterBody3D
## Another player's wizard: it goes where the snapshots from the host say, and no
## input, physics or trap of this computer moves it. Aboard the broom its seat
## holds it instead, and on the host its PlayerInput is what its player sends.
##
## Tree: RemoteWizard (CharacterBody3D, layer player, no mask)
##       |- CollisionShape3D, NameLabel (wizard_name_label.tscn)
##       |- VisualRoot (wizard_puppet.tscn)
##       |- PlayerInput (FlownInput), SeatController, HookPoint (Marker3D)
##       |- HandsController (CarryHands) > HoldPoint
##       '- WizardCosmetics
## The signals are WizardPlayer's, so sounds and effects treat both the same.
##
## Group asleep: its player dropped out, and nobody answers for it until they return.

signal tumble_started(duration: float, impact_dir: Vector3)
signal tumble_ended
signal cosmetic_detached(slot: StringName, prop: DetachedProp)
## Put somewhere by the host instead of walking there.
signal placed(at: Vector3)
## The host's broom threw this wizard off, or its hat: only its own computer can
## make that happen.
signal tumble_ordered(impulse: Vector3, duration: float)
signal cosmetic_ordered(slot: StringName, velocity: Vector3)

## What a wizard's BodySnapshot.flags say; the two bits above are its RaisedPage.Page.
enum Flag { GROUNDED = 1, CROUCHING = 2, TUMBLED = 4, HAT_OFF = 8, BEARD_OFF = 16,
	SEATED = 32, WINDED = 64 }
const RAISED_SHIFT: int = 7

const PLAYER_LAYER: int = 2
const PLAYER_LAYER_BIT: int = 1 << PLAYER_LAYER - 1
const PROP_SCENE: PackedScene = preload("res://scenes/player/detached_prop.tscn")
const TUMBLE_SEC: float = 1.6
const ASLEEP: StringName = &"asleep"

## Peer id of its player, 0 while they are away.
var player: int = 0
## Hanging from the winch, where RescueSync puts it.
var is_hanging: bool = false

var _buffer: SnapshotBuffer = SnapshotBuffer.new()
var _shown: BodySnapshot = BodySnapshot.new()
var _posture: WizardPosture = WizardPosture.new()
var _was_helped: bool = false
var _props: Dictionary[StringName, DetachedProp] = {}

@onready var _collider: CollisionShape3D = $CollisionShape3D
@onready var _capsule: CapsuleShape3D = _collider.shape as CapsuleShape3D
@onready var _visual: WizardVisual = $VisualRoot
@onready var _tilt: TumbleTilt = TumbleTilt.new(_visual)
@onready var _name_label: Label3D = $NameLabel
@onready var _cosmetics: WizardCosmetics = $WizardCosmetics
@onready var _input: FlownInput = $PlayerInput
@onready var _seat: SeatController = $SeatController
@onready var _hands: CarryHands = $HandsController
@onready var _shake: WizardVoiceModifier = WizardVoiceModifier.wear(_visual)


func _ready() -> void:
	_posture.setup(_collider, null, _visual)
	_cosmetics.setup(_visual, PROP_SCENE, 1.0)
	_cosmetics.cosmetic_detached.connect(_on_cosmetic_detached)
	# On foot only the visual turns; aboard the body took the broom's heading.
	_seat.disembarked.connect(func() -> void: global_rotation = Vector3.ZERO)


## What this computer's own wizard looks like to the others.
static func snapshot_of(wizard: WizardPlayer) -> BodySnapshot:
	var snapshot: BodySnapshot = BodySnapshot.new()
	snapshot.position = wizard.global_position
	snapshot.rotation = Quaternion(Vector3.UP, wizard.facing_yaw)
	snapshot.velocity = wizard.velocity
	snapshot.flags = (Flag.GROUNDED * int(wizard.is_grounded())
			| Flag.CROUCHING * int(wizard.is_crouching())
			| Flag.TUMBLED * int(wizard.is_tumbled())
			| Flag.HAT_OFF * int(wizard.is_cosmetic_detached(WizardCosmetics.SLOT_HAT))
			| Flag.BEARD_OFF * int(wizard.is_cosmetic_detached(WizardCosmetics.SLOT_BEARD))
			| Flag.SEATED * int(wizard.is_seated())
			| Flag.WINDED * int(wizard.is_winded())
			| CarryHands.of(wizard).raised.page << RAISED_SHIFT)
	return snapshot


func wear_slot(slot: int) -> void:
	_visual.set_color_variant(slot)
	_name_label.text = title()


func title() -> String: return WizardPalette.player_name(_visual.get_color_variant())
func color() -> Color: return WizardPalette.variant_color(_visual.get_color_variant())


## Whoever comes back does it in another run of the game, which counts time and
## everything else from zero.
func wake_up(peer_id: int, first: BodySnapshot) -> void:
	player = peer_id
	remove_from_group(ASLEEP)
	_name_label.text = title()
	_input.start_over()
	put(first)


## Only ever for long in a seat of the broom (WizardCrew).
func fall_asleep() -> void:
	player = 0
	add_to_group(ASLEEP)
	_name_label.text = "%s (ausente)" % title()
	show_talking(false)
	shake(0.0)
	if _buffer.is_empty():  # this computer never saw it awake
		var aboard: BodySnapshot = BodySnapshot.new()
		aboard.flags = Flag.GROUNDED | Flag.SEATED
		receive(aboard, 0.0)


func show_talking(talking: bool) -> void:
	_name_label.modulate = HudTheme.AMBER if talking else HudTheme.CREAM


## Hat and beard shake as loud (RMS) as the player is heard.
func shake(loudness: float) -> void:
	_shake.loudness = loudness


func receive(snapshot: BodySnapshot, now: float) -> void:
	_buffer.push(snapshot, now)


## The host put this wizard here: nothing it heard before counts any more.
func put(snapshot: BodySnapshot) -> void:
	_buffer = SnapshotBuffer.new()
	_shown = snapshot
	if not is_seated():
		global_position = snapshot.position


func advance(now: float, delta: float) -> void:
	if _buffer.is_empty():
		return
	var before: BodySnapshot = _shown
	_shown = _buffer.sample(now, delta)
	_input.let_go_in_silence(delta)
	# The seat holds whoever is aboard, and SEATED on foot is news from before.
	if not is_seated() and not _shown.has_flag(Flag.SEATED):
		global_position = _shown.position
	velocity = _shown.velocity
	_visual.rotation.y = 0.0 if is_seated() else _shown.rotation.get_euler().y
	_posture.update(delta, is_crouching())
	_hands.raised.page = (_shown.flags >> RAISED_SHIFT) as RaisedPage.Page
	_follow_tumble(before.has_flag(Flag.TUMBLED))
	_follow_cosmetic(WizardCosmetics.SLOT_HAT, Flag.HAT_OFF)
	_follow_cosmetic(WizardCosmetics.SLOT_BEARD, Flag.BEARD_OFF)
	_visual.update_animation(delta, Vector2(velocity.x, velocity.z).length(),
			is_grounded(), velocity.y, is_crouching(), _hands.get_hold_weight(), is_tumbled(),
			is_seated() and not _seat.is_sliding())
	if _shown.teleports != before.teleports:
		placed.emit(global_position)


## Solid to whoever walks into it, but never to somebody it walked into: a body
## moved by another player's input must not push this computer's wizard.
func give_way_to(wizard: WizardPlayer) -> void:
	if is_seated():
		return
	var apart: Vector3 = wizard.global_position - global_position
	var touching: bool = (Vector2(apart.x, apart.z).length() < _capsule.radius * 2.0
			and absf(apart.y) < _capsule.height - 0.05)
	set_collision_layer_value(PLAYER_LAYER, not touching)


func is_away() -> bool: return player == 0
func is_seated() -> bool: return _seat.is_seated()
## The host knows where it is, whatever its own computer says.
func is_carried() -> bool: return is_seated() or is_hanging
func is_grounded() -> bool: return _shown.has_flag(Flag.GROUNDED)
func is_crouching() -> bool: return _shown.has_flag(Flag.CROUCHING)
func is_tumbled() -> bool: return _shown.has_flag(Flag.TUMBLED)
func is_winded() -> bool: return _shown.has_flag(Flag.WINDED)


## On the host: what this player does with the broom right now.
func fly(tick: int, axes: Vector2, turbo: bool, brake: bool) -> void:
	_input.fly(tick, axes, turbo, brake)


## WizardPlayer's, for the broom that throws its crew off.
func trigger_tumble(impulse: Vector3, duration: float, _detach: bool = false) -> void:
	tumble_ordered.emit(impulse, duration)


## WizardPlayer's: true when this wizard has something to lose.
func detach_cosmetic(slot: StringName, base_velocity: Vector3 = Vector3.ZERO) -> bool:
	if _cosmetics.is_detached(slot):
		return false
	cosmetic_ordered.emit(slot, base_velocity)
	return true


## WizardPlayer's: true once per tumble. Its own computer gets it up earlier.
func assist_recovery() -> bool:
	if not is_tumbled() or _was_helped:
		return false
	_was_helped = true
	return true


func _follow_tumble(was_tumbled: bool) -> void:
	if is_tumbled() and not was_tumbled:
		_was_helped = false
		_hands.force_drop()
		_tilt.lie_down(TUMBLE_SEC)
		_visual.play_tumble(TUMBLE_SEC)
		tumble_started.emit(TUMBLE_SEC, velocity.normalized())
	elif was_tumbled and not is_tumbled():
		_tilt.stand_up()
		tumble_ended.emit()


func _follow_cosmetic(slot: StringName, off: Flag) -> void:
	var is_off: bool = _shown.has_flag(off)
	if is_off == _cosmetics.is_detached(slot):
		return
	if is_off:
		_cosmetics.detach(slot, velocity)
	else:
		_cosmetics.reattach(slot)
		_drop_prop(slot)


## Only its owner can pick it up, so here it is off every layer that hands reach.
func _on_cosmetic_detached(slot: StringName, prop: DetachedProp) -> void:
	prop.collision_layer = 0
	_props[slot] = prop
	cosmetic_detached.emit(slot, prop)


func _drop_prop(slot: StringName) -> void:
	_props[slot].queue_free()
	_props.erase(slot)


func _exit_tree() -> void:
	for slot: StringName in _props.keys():
		_drop_prop(slot)

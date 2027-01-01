class_name SpellAltar
extends StaticBody3D
## Where the grimoire gets one spell: held beside a lit altar for COPY_S it copies the
## spell, and the altar goes dark until the next night (GDD 3.3). The host measures it
## (GrimoireSync), and this shows on every computer how far the copy is.
##
## Tree: SpellAltar (StaticBody3D, layers world_static, interactable and vision_occluder,
##       group spell_altars)
##       |- CollisionShape3D
##       |- Model (prop_altar.glb) > AltarPedestal, rune_glow, RuneRing, Crystal, Husk (the
##       |  crystal once spent), Beam, Thread (MeshInstance3D)
##       |- Glow (OmniLight3D), Words (Label3D, altar_name.gd)
##       '- AltarChannel (vfx_altar_channel.tscn)

enum State { LIT, COPYING, DARK }

const GROUP: StringName = &"spell_altars"
const COPY_S: float = 3.0
const REACH_M: float = 2.6
const COLD: Material = preload("res://assets/materials/arena_pit_indigo.tres")
const CRYSTAL_M: float = 1.72
const CRYSTAL_FALLEN_M: float = 1.16
const FALL_S: float = 0.28
const RING_LOW_M: float = 0.24
const RING_FALLEN_M: float = 0.17
const BOWL_M: float = 1.1
const BEAM_M: float = 5.0
const GLOW_IDLE: float = 1.4
const GLOW_FULL: float = 7.0
const GLOW_M: float = 5.5
## The sun's shadow costs up to four draw calls for each altar, seen or not.
const SHADOW_M: float = 30.0

@export var spell: SpellData

var state: State = State.LIT

var _book: Node3D = null
## How much of the copy is shown, from 0 to COPY_S; interrupted, it runs back.
var _shown_s: float = 0.0
var _age: float = 0.0
var _falling: Tween = null

@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _hum: AudioStreamPlayer3D = _audio.player_on(&"spell_copy", self)
@onready var _runes: MeshInstance3D = $Model/rune_glow
@onready var _ring: MeshInstance3D = $Model/RuneRing
@onready var _crystal: MeshInstance3D = $Model/Crystal
@onready var _husk: MeshInstance3D = $Model/Husk
@onready var _beam: MeshInstance3D = $Model/Beam
@onready var _thread: MeshInstance3D = $Model/Thread
@onready var _glow: OmniLight3D = $Glow
@onready var _words: Label3D = $Words
@onready var _channel: AltarChannel = $AltarChannel


func _ready() -> void:
	var pedestal: MeshInstance3D = $Model/AltarPedestal
	var shadow: MeshInstance3D = pedestal.duplicate() as MeshInstance3D
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow.visibility_range_end = SHADOW_M
	pedestal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pedestal.add_sibling(shadow)
	if owner != null and owner.scene_file_path in IslandLayout.MODULE_SCENES.values():
		light_only(owner as Node3D)
	_show_lit()


## Nothing stops a light without shadow, so its glow ends where the next room of the market starts.
func light_only(room: Node3D) -> void:
	var from_middle: Vector3 = room.to_local(global_position).abs()
	_glow.omni_range = minf(GLOW_M, IslandLayout.NEXT_ROOM_M - maxf(from_middle.x, from_middle.z))


## The closest one within that wizard's reach, or null.
static func near(wizard: Node3D) -> SpellAltar:
	return Interactable.closest_in(GROUP, wizard, REACH_M) as SpellAltar


## book is what the light ties the altar to while it copies.
func show_state(new_state: State, book: Node3D) -> void:
	if new_state == state:
		return
	var before: State = state
	state = new_state
	_book = book
	_hum.stop()
	if state == State.COPYING:
		_hum.play()
	elif state == State.DARK:
		_go_dark(before == State.COPYING)
	elif before == State.DARK:
		_show_lit()


func _process(delta: float) -> void:
	_age += delta
	_shown_s = minf(_shown_s + delta, COPY_S) if state == State.COPYING \
			else maxf(_shown_s - 4.0 * delta, 0.0)
	var done: float = _shown_s / COPY_S
	_crystal.rotate_y((0.9 + 11.0 * done) * delta)
	_crystal.position.y = CRYSTAL_M + 0.05 * sin(_age * 2.0) + 0.22 * done
	_ring.position.y = lerpf(RING_LOW_M, _crystal.position.y, done)
	_ring.scale = Vector3.ONE * lerpf(1.0, 0.5, done)
	_ring.rotate_y((0.3 + 4.0 * done) * delta)
	_glow.light_energy = lerpf(GLOW_IDLE, GLOW_FULL, done)
	_beam.visible = done > 0.0
	_beam.scale = Vector3(1.0, maxf(done, 0.01), 1.0)
	_beam.position.y = BOWL_M + BEAM_M * 0.5 * _beam.scale.y
	_channel.set_progress(done)
	_tie_to_book()


func _tie_to_book() -> void:
	_thread.visible = state == State.COPYING
	if not _thread.visible:
		return
	var from: Vector3 = _crystal.global_position
	var way: Vector3 = _book.global_position - from
	_thread.global_transform = Transform3D(
			Basis(Quaternion(Vector3.UP, way.normalized())).scaled_local(
			Vector3(1.0, way.length(), 1.0)), from + way * 0.5)


func _show_lit() -> void:
	if _falling != null:
		_falling.kill()
	set_process(true)
	_shown_s = 0.0
	_crystal.rotation = Vector3.ZERO
	_crystal.material_override = null
	_crystal.show()
	_husk.hide()
	_runes.material_override = null
	_ring.material_override = null
	_words.modulate.a = 1.0
	_words.text = "%s\n%s" % [tr(spell.display_name), tr(spell.theme_name())]


## The crystal breaks in the bowl, the ring drops onto the step and every rune goes out.
func _go_dark(just_copied: bool) -> void:
	set_process(false)
	_shown_s = 0.0
	_beam.visible = false
	_thread.visible = false
	_channel.stop()
	_crystal.material_override = COLD
	_runes.material_override = COLD
	_ring.material_override = COLD
	_ring.scale = Vector3.ONE
	_words.modulate.a = 0.55
	_words.text = tr("%s\njá copiada") % tr(spell.display_name)
	_falling = create_tween().set_parallel()
	_falling.tween_property(_crystal, ^"position:y", CRYSTAL_FALLEN_M, FALL_S).set_trans(
			Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_falling.tween_property(_crystal, ^"rotation:z", 1.2, FALL_S)
	_falling.tween_callback(_break_crystal).set_delay(FALL_S)
	_falling.tween_property(_ring, ^"position:y", RING_FALLEN_M, 0.45).set_trans(
			Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if just_copied:
		_audio.play_at(&"ring_success", _crystal.global_position)
		_glow.light_energy = GLOW_FULL * 2.0
	_falling.tween_property(_glow, ^"light_energy", 0.0, 0.6)


func _break_crystal() -> void:
	_crystal.hide()
	_husk.show()

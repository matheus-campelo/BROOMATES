class_name SpellAltar
extends StaticBody3D
## Transcription altar on the island (M2.4). A wizard holding the Grimoire channels for
## 3.0 s to copy its spell into the book. Once spent, it stays dim until the next night.
## Emits progress signals ready for M2.7d's AltarChannelVfx.
##
## Tree: SpellAltar (StaticBody3D, layers 1+10, group spell_altars)
##       |- PedestalMesh, CollisionShape3D, RuneMesh
##       |- AltarLight (OmniLight3D, shadow_enabled = false)
##       |- ProgressLabel (Label3D)
##       '- InteractArea (Interactable, Area3D layer 8, group interactable)

signal channel_started(altar: SpellAltar)
signal channel_progress(altar: SpellAltar, ratio: float)
signal channel_completed(altar: SpellAltar, spell: SpellData)
signal channel_cancelled(altar: SpellAltar)

const CHANNEL_DURATION_S: float = 3.0
const RUNE_ACTIVE: Material = preload("res://assets/materials/emissive_arcane.tres")
const RUNE_SPENT: Material = preload("res://assets/materials/toy_matte_base.tres")

@export var spell: SpellData = null

var spent: bool = false
var channel_ratio: float = 0.0
var _channeling: bool = false
var _copy_sfx: AudioStreamPlayer3D = null

@onready var _rune_mesh: MeshInstance3D = $RuneMesh
@onready var _light: OmniLight3D = $AltarLight
@onready var _progress_label: Label3D = $ProgressLabel
@onready var _interact_area: Interactable = $InteractArea


func _ready() -> void:
	if not is_in_group(&"spell_altars"):
		add_to_group(&"spell_altars")
	_setup_audio()
	_refresh_visual()


func _exit_tree() -> void:
	_stop_sfx()


func set_spell_data(data: SpellData) -> void:
	spell = data
	_refresh_visual()


func get_interact_area() -> Interactable:
	return _interact_area


func is_channeling() -> bool:
	return _channeling


func set_channel_state(active: bool, ratio: float) -> void:
	if spent:
		_stop_channel_if_needed()
		return
	var clamped: float = clampf(ratio, 0.0, 1.0)
	if active and not _channeling:
		_channeling = true
		channel_ratio = clamped
		_start_sfx()
		channel_started.emit(self)
		channel_progress.emit(self, channel_ratio)
	elif active and _channeling:
		channel_ratio = clamped
		channel_progress.emit(self, channel_ratio)
	elif not active and _channeling:
		_channeling = false
		channel_ratio = 0.0
		_stop_sfx()
		channel_cancelled.emit(self)
	_refresh_visual()


func mark_spent() -> void:
	var was_active: bool = _channeling
	spent = true
	_channeling = false
	channel_ratio = 1.0
	_stop_sfx()
	_refresh_visual()
	if was_active or spell != null:
		channel_completed.emit(self, spell)


func reset_for_night() -> void:
	spent = false
	_channeling = false
	channel_ratio = 0.0
	_stop_sfx()
	_refresh_visual()


func _stop_channel_if_needed() -> void:
	if _channeling:
		_channeling = false
		channel_ratio = 0.0
		_stop_sfx()
		channel_cancelled.emit(self)


func _setup_audio() -> void:
	var audio: AudioManagerNode = get_node_or_null(^"/root/AudioManager") as AudioManagerNode
	if audio != null:
		_copy_sfx = audio.player_on(&"spell_copy", self)


func _start_sfx() -> void:
	if _copy_sfx != null and is_instance_valid(_copy_sfx) and not _copy_sfx.playing:
		_copy_sfx.play()


func _stop_sfx() -> void:
	if _copy_sfx != null and is_instance_valid(_copy_sfx) and _copy_sfx.playing:
		_copy_sfx.stop()


func _refresh_visual() -> void:
	if _rune_mesh != null:
		_rune_mesh.material_override = RUNE_SPENT if spent else RUNE_ACTIVE
	if _light != null:
		_light.visible = not spent
		_light.shadow_enabled = false
		_light.light_energy = 1.8 if _channeling else 1.0
	if _interact_area != null:
		var spell_name: String = spell.display_name if spell != null else "Magia"
		_interact_area.words = "" if spent else "[Segure E] Transcrever %s" % spell_name
	if _progress_label != null:
		var label_name: String = spell.display_name if spell != null else "Altar"
		if spent:
			_progress_label.text = "%s\n(esgotado)" % label_name
		elif _channeling:
			_progress_label.text = "%s\n%d%%" % [label_name, roundi(channel_ratio * 100.0)]
		else:
			_progress_label.text = label_name

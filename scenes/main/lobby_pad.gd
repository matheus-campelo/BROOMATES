class_name LobbyPad
extends Node3D
## One player's place on the dock: their emblem on the floor, and their wizard,
## who drops from the sky on arrival and is thrown back up on leaving.
##
## Tree: Pad (Node3D)
##       |- Emblem (WizardPalette.build_back_emblem, laid flat), DustPuff
##       |- Tag (CanvasLayer) > NameLabel (Label, kept over the wizard's hat: text
##       |    drawn in the world comes out grey from the tonemapper) and, beside it
##       |    while the player talks, Talking (Panel) > Glyph (VoiceGlyph)
##       '- WizardVisual while the place is taken

signal landed(pad: LobbyPad)

const WIZARD_SCENE: PackedScene = preload("res://scenes/player/wizard_puppet.tscn")
const DUST_SCENE: PackedScene = preload("res://scenes/vfx/vfx_dust_puff.tscn")
const SKY_HEIGHT: float = 9.0
const FALL_SEC: float = 0.62
const EMBLEM_SCALE: float = 3.9
const NAME_HEIGHT: float = 2.28
const TALKING_GAP: float = 10.0
## How much wider the emblem gets with the loudest voice.
const VOICE_SWELL: float = 0.16

@export_range(0, 3) var slot: int = 0

var _wizard: WizardVisual = null
var _shake: WizardVoiceModifier = null
var _loudness: float = 0.0
var _talking: bool = false
var _falling: bool = false
var _arrival: Tween = null
var _time: float = 0.0
var _emblem: Node3D = null
var _dust: DustPuff = null

@onready var _tag: CanvasLayer = $Tag
@onready var _name_label: Label = $Tag/NameLabel
@onready var _badge: Panel = $Tag/Talking
@onready var _glyph: VoiceGlyph = $Tag/Talking/Glyph


func _ready() -> void:
	_emblem = WizardPalette.build_back_emblem()
	WizardPalette.set_emblem_variant(_emblem, slot)
	_emblem.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_emblem.scale = Vector3.ZERO
	add_child(_emblem)
	_dust = DUST_SCENE.instantiate() as DustPuff
	add_child(_dust)
	_name_label.theme = HudTheme.build()
	var round_plate: StyleBoxFlat = HudTheme.label_panel_style()
	round_plate.set_corner_radius_all(24)
	_badge.add_theme_stylebox_override(&"panel", round_plate)


func _process(delta: float) -> void:
	_time += delta
	var swell: float = VOICE_SWELL * minf(_loudness / VoiceGlyph.FULL_RMS, 1.0)
	var width: float = EMBLEM_SCALE * (1.0 + swell if _wizard != null
			else 0.72 + 0.04 * sin(_time * 2.4 + slot))
	_emblem.scale = _emblem.scale.lerp(Vector3(width, width, 1.0), 1.0 - exp(-9.0 * delta))
	if _wizard == null:
		return
	_wizard.update_animation(delta, 0.0, not _falling, -9.0 if _falling else 0.0,
			false, 0, false)
	var above: Vector2 = get_viewport().get_camera_3d().unproject_position(
			global_position + Vector3.UP * NAME_HEIGHT)
	_name_label.position = above - Vector2(_name_label.size.x * 0.5, _name_label.size.y)
	_badge.position = _name_label.position + Vector2(
			-_badge.size.x - TALKING_GAP, (_name_label.size.y - _badge.size.y) * 0.5)
	_badge.scale = _badge.scale.lerp(Vector2.ONE * float(_talking), 1.0 - exp(-20.0 * delta))
	_badge.visible = _badge.scale.x > 0.02


## The wizard shakes, the emblem swells and the glyph fills with the voice (RMS).
func show_voice(rms: float, talking: bool) -> void:
	_loudness = rms
	_talking = talking
	_shake.loudness = rms
	_glyph.show_voice(rms, HudTheme.AMBER)


func welcome(is_you: bool, delay_sec: float) -> void:
	_name_label.text = "Você" if is_you else WizardPalette.player_name(slot)
	_name_label.add_theme_color_override(&"font_color",
			HudTheme.AMBER if is_you else HudTheme.CREAM)
	var wizard: WizardVisual = WIZARD_SCENE.instantiate() as WizardVisual
	wizard.set_color_variant(slot)
	_wizard = wizard
	_falling = true
	wizard.position.y = SKY_HEIGHT
	add_child(wizard)
	_shake = WizardVoiceModifier.wear(wizard)
	_arrival = wizard.create_tween()
	_arrival.tween_interval(delay_sec)
	_arrival.tween_property(wizard, ^"position:y", 0.0, FALL_SEC) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_arrival.tween_callback(_land)
	_arrival.tween_property(wizard, ^"scale", Vector3(1.28, 0.66, 1.28), 0.07)
	_arrival.tween_property(wizard, ^"scale", Vector3.ONE, 0.6) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func farewell() -> void:
	# Someone can leave while still falling: a landing after this would bring the
	# name back over an empty place.
	_arrival.kill()
	var wizard: WizardVisual = _wizard
	_wizard = null
	_tag.hide()
	_dust.play(0.8)
	var leave: Tween = wizard.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	leave.tween_property(wizard, ^"scale", Vector3(1.22, 0.68, 1.22), 0.12).set_ease(Tween.EASE_OUT)
	leave.tween_property(wizard, ^"position:y", SKY_HEIGHT, 0.55)
	leave.parallel().tween_property(wizard, ^"scale", Vector3(0.88, 1.18, 0.88), 0.16)
	leave.parallel().tween_property(wizard, ^"rotation:y", TAU * 2.0, 0.55)
	leave.tween_callback(wizard.queue_free)


func _land() -> void:
	_falling = false
	_tag.show()
	_dust.play(1.4)
	landed.emit(self)

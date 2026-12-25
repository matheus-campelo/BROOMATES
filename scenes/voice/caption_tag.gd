class_name CaptionTag
extends PanelContainer
## A sound in words and the way it came from, for as long as it takes to read.
##
## Tree: CaptionTag (PanelContainer, caption_tag.tscn)
##       '- Row (HBoxContainer) > Caption (Label), Way (WayMark)

const STAY_SEC: float = 3.0
const FADE_SEC: float = 0.4

var _tween: Tween = null

@onready var _caption: Label = $Row/Caption
@onready var _way: WayMark = $Row/Way


func _ready() -> void:
	add_theme_stylebox_override(&"panel", HudTheme.label_panel_style())
	_way.tint = HudTheme.AMBER


func get_caption() -> String:
	return _caption.text


func hear(caption: String, at: Vector3) -> void:
	_caption.text = caption
	_way.place = at
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"modulate", Color.WHITE, 0.2).from(Color(2.0, 2.0, 2.0))
	_tween.tween_interval(STAY_SEC)
	_tween.tween_property(self, ^"modulate:a", 0.0, FADE_SEC)
	_tween.tween_callback(queue_free)

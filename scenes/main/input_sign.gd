extends Label3D
## GameWorld/SignTakeoff, SignTumble and GalleryPortal: the printed text includes
## action slots, unlike the changing state on FlightSign and LocalTraining.

@onready var _template: String = text


func _ready() -> void:
	InputGlyphs.live.changed.connect(_write)
	_write()


func _write() -> void:
	text = InputGlyphs.live.text(_template)

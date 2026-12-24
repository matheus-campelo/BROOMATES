class_name FittedLayer
extends CanvasLayer
## The project draws UI in raw pixels. This layer scales its Controls so that they
## look the same in any window, as MainMenu does for the whole menu.
##
## Tree: FittedLayer (CanvasLayer) > Controls that fill the window (no anchors)


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var window: Vector2 = get_viewport().get_visible_rect().size
	var ratio: Vector2 = window / MainMenu.DESIGN_SIZE
	var factor: float = minf(ratio.x, ratio.y)
	scale = Vector2.ONE * factor
	for child: Control in get_children():
		child.size = window / factor

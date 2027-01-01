class_name GalleryPortal
extends Node3D
## Diegetic signpost on the dock that opens AssetGallery (M3 3D model preview).
## Instantiated by Route._ready() only during local training.
##
## Tree: GalleryPortal (gallery_portal.tscn)
##       |- Post (StaticBody3D, layer 513, mask 0) > Stake, Board (SignBoard), PostShape
##       '- Reach (Interactable, layer 128 > Shape)

const GALLERY_SCENE_PATH: String = "res://scenes/world/asset_gallery.tscn"

@onready var _reach: Interactable = $Reach
@onready var _board: SignBoard = $Post/Board
@onready var _hint: String = _board.body


func _ready() -> void:
	_reach.used.connect(_on_used)
	InputGlyphs.live.changed.connect(_write)
	_write()


func open_gallery() -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file(GALLERY_SCENE_PATH)


func _write() -> void:
	_board.body = InputGlyphs.live.text(tr(_hint))


func _on_used(_wizard: WizardPlayer) -> void:
	open_gallery()

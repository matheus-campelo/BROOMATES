extends "res://scenes/main/graphics_preset.gd"
## Cena de teste minima do M0.3 (nao e a arena do M0.4): piso greybox, vassoura
## ancorada no chao e camera que segue. Serve para exercitar os 2 controles
## locais e para os screenshots do PR.
##
## Arvore: BroomTest (Node3D)
## |- WorldEnvironment, Sun (DirectionalLight3D): names graphics_preset.gd looks
## |    for, so `-- --mood=cold --preset=low` works here
## |- Floor (StaticBody3D layer 1) + CollisionShape3D + MeshInstance3D
## |- PillarA/B/C (StaticBody3D) referencias de altura/distancia
## |- Broom (instancia de broom.tscn)
## |- LookDev (Node3D): Altar, Showcase, Crate (Bottle, Crt), Puddle, SmallPuddle
## |    and Lantern, the test props of the special materials (M2.7b)
## |- FollowCamera (Camera3D)
## '- HUD (CanvasLayer) > ControlsLabel (Label)

var _broom: Broom
var _camera: Camera3D
var _label: Label


func _ready() -> void:
	super._ready()
	_broom = $Broom as Broom
	_camera = $FollowCamera as Camera3D
	_label = $HUD/ControlsLabel as Label
	InputGlyphs.live.changed.connect(_update_label)
	_broom.anchor_engaged.connect(_on_anchor_changed)
	_broom.anchor_released.connect(_on_anchor_changed)
	_update_label()


func _input(event: InputEvent) -> void:
	InputGlyphs.live.observe(event, 0.18, true)


func _process(_delta: float) -> void:
	if _broom == null:
		return
	var target: Vector3 = _broom.global_position
	var back: Vector3 = _broom.global_transform.basis.z
	back.y = 0.0
	back = back.normalized()
	var desired: Vector3 = target + back * 6.5 + Vector3.UP * 2.6
	_camera.global_position = _camera.global_position.lerp(desired, 0.14)
	_camera.look_at(target + Vector3.UP * 0.5, Vector3.UP)


func _on_anchor_changed() -> void:
	_update_label()


func _update_label() -> void:
	var state: String = "ANCORADA (segure [{p2_alt_up}] p/ decolar)" if _broom.is_anchored() else "VOANDO" # untranslated: dev scene
	_label.text = InputGlyphs.live.text("M0.3 Vassoura compartilhada - %s\n[{grab_interact}] embarca/desembarca | P1 {p1_yaw_left}/{p1_yaw_right}+{broom_pitch_up}+{p1_turbo} | P2 {p2_alt_up}/{p2_alt_down}+{p2_winch} freio\nPouse devagar: a ancora engata sozinha." % state) # untranslated: dev scene

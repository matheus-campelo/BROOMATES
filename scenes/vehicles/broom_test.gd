extends Node3D
## Cena de teste minima do M0.3 (nao e a arena do M0.4): piso greybox, vassoura
## ancorada no chao e camera que segue. Serve para exercitar os 2 controles
## locais e para os screenshots do PR.
##
## Arvore: BroomTest (Node3D)
## |- WorldEnvironment, Sun (DirectionalLight3D)
## |- Floor (StaticBody3D layer 1) + CollisionShape3D + MeshInstance3D
## |- PillarA/B/C (StaticBody3D) referencias de altura/distancia
## |- Broom (instancia de broom.tscn)
## |- FollowCamera (Camera3D)
## '- HUD (CanvasLayer) > ControlsLabel (Label)

var _broom: Broom
var _camera: Camera3D
var _label: Label


func _ready() -> void:
	_broom = $Broom as Broom
	_camera = $FollowCamera as Camera3D
	_label = $HUD/ControlsLabel as Label
	_broom.anchor_engaged.connect(_on_anchor_changed)
	_broom.anchor_released.connect(_on_anchor_changed)
	_update_label()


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
	var state: String = "ANCORADA (segure Seta Cima p/ decolar)" if _broom.is_anchored() else "VOANDO"
	_label.text = "M0.3 Vassoura compartilhada - %s
E embarca/desembarca (ancorada) | P1 A/D+Shift | P2 Setas+Enter freio
Pouse devagar: a ancora engata sozinha." % state

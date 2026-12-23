class_name WizardVisual
extends Node3D
## Visual do mago (M0.5, antecipacao do M4.1a): instancia o modelo
## game-ready `char_wizard.glb` sob o VisualRoot e expoe animacao,
## chapeu/barba destacaveis e variante de cor p/ o `WizardPlayer`.
##
## Arvore (modelo presente):
##   VisualRoot (este script)
##   |- WizardModel (GLB) / wizard_rig / Skeleton3D + 12 MeshInstance3D
##   |- LedgeLowRay / LedgeHighRay (raycasts do M0.2, na cena)
##   `- AnimationPlayer (WizardAnimator, biblioteca procedural)
## Sem o GLB (binario LFS ainda nao subiu) monta o greybox do M0.2 em
## codigo, p/ o jogo e o CI seguirem verdes; o tombo usa o tween do player.

const MODEL_PATH: String = "res://assets/models/char_wizard.glb"
const SLOT_HAT: StringName = &"hat"
const SLOT_BEARD: StringName = &"beard"
const GREYBOX_TINTS: Array[Color] = [
	Color(0.23, 0.49, 0.85), Color(0.55, 0.3, 0.8),
	Color(0.82, 0.28, 0.3), Color(0.3, 0.68, 0.38),
]

var _model: Node3D = null
var _skeleton: Skeleton3D = null
var _meshes: Dictionary = {}
var _templates: Dictionary = {}
var _sockets: Dictionary = {}
var _greybox_tint_materials: Array[StandardMaterial3D] = []
var _variant: int = 0

@onready var _animator: WizardAnimator = $AnimationPlayer


func _ready() -> void:
	if FileAccess.file_exists(MODEL_PATH):
		_build_model()
	else:
		print("WizardVisual: %s ausente, usando greybox do M0.2" % MODEL_PATH)
		_build_greybox()


func has_model() -> bool:
	return _model != null


func get_skeleton() -> Skeleton3D:
	return _skeleton


func get_animator() -> WizardAnimator:
	return _animator


func get_color_variant() -> int:
	return _variant


func update_animation(delta: float, horizontal_speed: float, grounded: bool,
		vertical_velocity: float, crouching: bool, hold_weight: int, tumbled: bool) -> void:
	_animator.update_locomotion(delta, horizontal_speed, grounded,
		vertical_velocity, crouching, hold_weight, tumbled)


func play_tumble(duration: float) -> void:
	_animator.play_tumble(duration)


func play_pickup() -> void:
	_animator.play_pickup()


func set_cosmetic_visible(slot: StringName, cosmetic_visible: bool) -> void:
	var node: Node3D = _meshes.get(slot, null) as Node3D
	if node != null:
		node.visible = cosmetic_visible


func is_cosmetic_visible(slot: StringName) -> bool:
	var node: Node3D = _meshes.get(slot, null) as Node3D
	return node != null and node.visible


func get_cosmetic_template(slot: StringName) -> Node3D:
	return _templates.get(slot, null) as Node3D


func get_cosmetic_spawn_position(slot: StringName) -> Vector3:
	if _skeleton != null:
		var bone_name: String = "HatBone" if slot == SLOT_HAT else "BeardBone"
		var idx: int = _skeleton.find_bone(bone_name)
		if idx >= 0:
			return _skeleton.global_transform * _skeleton.get_bone_global_pose(idx).origin
	var socket: Node3D = _sockets.get(slot, null) as Node3D
	return socket.global_position if socket != null else global_position


func set_color_variant(variant: int) -> void:
	_variant = clampi(variant, 0, WizardPalette.VARIANT_COUNT - 1)
	if _model != null:
		_apply_model_variant()
	else:
		for material: StandardMaterial3D in _greybox_tint_materials:
			material.albedo_color = GREYBOX_TINTS[_variant]


func _build_model() -> void:
	var scene: PackedScene = load(MODEL_PATH) as PackedScene
	if scene == null:
		_build_greybox()
		return
	_model = scene.instantiate() as Node3D
	_model.name = "WizardModel"
	add_child(_model)
	_skeleton = _model.find_child("Skeleton3D", true, false) as Skeleton3D
	if _skeleton == null:
		push_error("WizardVisual: GLB sem Skeleton3D")
		return
	_meshes[SLOT_HAT] = _skeleton.get_node_or_null("hat") as MeshInstance3D
	_meshes[SLOT_BEARD] = _skeleton.get_node_or_null("beard") as MeshInstance3D
	_templates[SLOT_HAT] = _make_detached_template(_meshes[SLOT_HAT] as MeshInstance3D)
	_templates[SLOT_BEARD] = _make_detached_template(_meshes[SLOT_BEARD] as MeshInstance3D)
	# Templates como filhos ocultos: fora da arvore, o free() no _exit_tree
	# gerava ERROR de material nulo no rendering dummy (headless/CI).
	for template: Node in _templates.values():
		var wrapper: Node3D = template as Node3D
		if wrapper != null and wrapper.get_parent() == null:
			wrapper.visible = false
			add_child(wrapper)
	_animator.setup(_skeleton, get_path_to(_skeleton))
	if _variant != 0:
		_apply_model_variant()


func _make_detached_template(mesh_instance: MeshInstance3D) -> Node3D:
	# Copia nao-skinned da peca real, recentrada na origem p/ o DetachedProp.
	var wrapper: Node3D = Node3D.new()
	if mesh_instance == null or mesh_instance.mesh == null:
		return wrapper
	var copy: MeshInstance3D = mesh_instance.duplicate() as MeshInstance3D
	copy.skeleton = NodePath("")
	copy.skin = null
	copy.visible = true
	copy.position = -mesh_instance.mesh.get_aabb().get_center()
	copy.rotation = Vector3.ZERO
	copy.scale = Vector3.ONE
	wrapper.add_child(copy)
	return wrapper


func _apply_model_variant() -> void:
	var targets: Array[Node] = []
	targets.append_array(_skeleton.get_children())
	for template: Node in _templates.values():
		if template != null:
			targets.append_array(template.get_children())
	for child: Node in targets:
		var mesh_instance: MeshInstance3D = child as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		for surface: int in mesh_instance.mesh.get_surface_count():
			var base: Material = mesh_instance.mesh.surface_get_material(surface)
			var standard: StandardMaterial3D = base as StandardMaterial3D
			if standard == null:
				continue
			if _variant == 0:
				mesh_instance.set_surface_override_material(surface, null)
			else:
				var tinted: StandardMaterial3D = standard.duplicate() as StandardMaterial3D
				tinted.albedo_texture = WizardPalette.variant_texture(
					standard.albedo_texture, _variant)
				mesh_instance.set_surface_override_material(surface, tinted)


func _build_greybox() -> void:
	var poncho: StandardMaterial3D = _matte(GREYBOX_TINTS[_variant], 0.84)
	var skin: StandardMaterial3D = _matte(Color(0.95, 0.82, 0.7), 0.82)
	var dark: StandardMaterial3D = _matte(Color(0.11, 0.11, 0.13), 0.8)
	var hat_mat: StandardMaterial3D = _matte(Color(0.22, 0.18, 0.35), 0.86)
	var beard_mat: StandardMaterial3D = _matte(Color(0.94, 0.92, 0.88), 0.88)
	_greybox_tint_materials = [poncho]
	var body: MeshInstance3D = _mesh(CapsuleMesh.new(), poncho, Vector3(0.0, 0.56, 0.0))
	(body.mesh as CapsuleMesh).radius = 0.36
	(body.mesh as CapsuleMesh).height = 1.08
	add_child(body)
	var head: MeshInstance3D = _mesh(SphereMesh.new(), skin, Vector3(0.0, 1.18, 0.0))
	(head.mesh as SphereMesh).radius = 0.27
	(head.mesh as SphereMesh).height = 0.54
	add_child(head)
	for side: float in [-0.09, 0.09]:
		var eye: MeshInstance3D = _mesh(SphereMesh.new(), dark, Vector3(side, 1.22, -0.24))
		(eye.mesh as SphereMesh).radius = 0.036
		(eye.mesh as SphereMesh).height = 0.072
		add_child(eye)
	var hat_socket: Marker3D = Marker3D.new()
	hat_socket.name = "HatSocket"
	hat_socket.position = Vector3(0.0, 1.38, 0.0)
	add_child(hat_socket)
	var hat_visual: Node3D = Node3D.new()
	hat_visual.name = "HatVisual"
	hat_socket.add_child(hat_visual)
	var brim: MeshInstance3D = _mesh(CylinderMesh.new(), hat_mat, Vector3.ZERO)
	(brim.mesh as CylinderMesh).top_radius = 0.42
	(brim.mesh as CylinderMesh).bottom_radius = 0.44
	(brim.mesh as CylinderMesh).height = 0.06
	hat_visual.add_child(brim)
	var cone: MeshInstance3D = _mesh(CylinderMesh.new(), hat_mat, Vector3(0.0, 0.32, 0.0))
	(cone.mesh as CylinderMesh).top_radius = 0.03
	(cone.mesh as CylinderMesh).bottom_radius = 0.26
	(cone.mesh as CylinderMesh).height = 0.62
	hat_visual.add_child(cone)
	var beard_socket: Marker3D = Marker3D.new()
	beard_socket.name = "BeardSocket"
	beard_socket.position = Vector3(0.0, 1.04, -0.24)
	add_child(beard_socket)
	var beard_visual: Node3D = Node3D.new()
	beard_visual.name = "BeardVisual"
	beard_socket.add_child(beard_visual)
	var beard: MeshInstance3D = _mesh(CylinderMesh.new(), beard_mat, Vector3(0.0, -0.14, 0.0))
	(beard.mesh as CylinderMesh).top_radius = 0.2
	(beard.mesh as CylinderMesh).bottom_radius = 0.08
	(beard.mesh as CylinderMesh).height = 0.38
	beard_visual.add_child(beard)
	_meshes[SLOT_HAT] = hat_visual
	_meshes[SLOT_BEARD] = beard_visual
	_templates[SLOT_HAT] = hat_visual
	_templates[SLOT_BEARD] = beard_visual
	_sockets[SLOT_HAT] = hat_socket
	_sockets[SLOT_BEARD] = beard_socket


func _matte(color: Color, roughness: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _mesh(mesh: Mesh, material: Material, pos: Vector3) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	return instance

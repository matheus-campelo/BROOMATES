class_name WizardVisual
extends Node3D
## Visual do mago (M0.5): instancia `char_wizard.glb` sob o VisualRoot e
## expoe animacao (+ camada de vida), chapeu/barba destacaveis, cor P1-P4
## (shader, ver WizardPalette) e emblema de costas por jogador.
## Falha de asset e RUIDOSA: GLB ausente/ilegivel/sem Skeleton3D gera
## push_error nomeado + `is_asset_failed()` e so entao o greybox de
## emergencia do M0.2 (nunca um personagem trocado em silencio).

const MODEL_PATH: String = "res://assets/models/char_wizard.glb"
const SLOT_HAT: StringName = &"hat"
const SLOT_BEARD: StringName = &"beard"
const EMBLEM_BONE: StringName = &"chest"
# Costas do manto (AABB do robe: z max ~0.29, peito em y~0.82).
const EMBLEM_OFFSET: Vector3 = Vector3(0.0, -0.01, 0.305)

var _model: Node3D = null
var _skeleton: Skeleton3D = null
var _meshes: Dictionary = {}
var _templates: Dictionary = {}
var _sockets: Dictionary = {}
var _greybox_tint_materials: Array[StandardMaterial3D] = []
var _emblem: Node3D = null
var _variant_meshes: Array[MeshInstance3D] = []
var _variant_surfaces: Array[int] = []
var _variant_bases: Array[StandardMaterial3D] = []
var _variant_materials: Array = []  # por alvo: [null, P2, P3, P4] prontos
var _variant: int = 0
var _asset_failed: bool = false
var _life_rig: WizardLifeRig = null
@onready var _animator: WizardAnimator = $AnimationPlayer


func _ready() -> void:
	_build_model()


func has_model() -> bool:
	return _model != null


func is_asset_failed() -> bool:
	return _asset_failed


func get_skeleton() -> Skeleton3D:
	return _skeleton


func get_animator() -> WizardAnimator:
	return _animator


func get_life_rig() -> WizardLifeRig:
	return _life_rig


func get_color_variant() -> int:
	return _variant


func update_animation(delta: float, horizontal_speed: float, grounded: bool,
		vertical_velocity: float, crouching: bool, hold_weight: int, tumbled: bool,
		seated: bool = false) -> void:
	_animator.update_locomotion(delta, horizontal_speed, grounded,
		vertical_velocity, crouching, hold_weight, tumbled, seated)
	if _life_rig != null:
		_life_rig.feed(delta, global_position, global_rotation.y, horizontal_speed,
			grounded, hold_weight, seated, tumbled)


func play_tumble(duration: float) -> void:
	_animator.play_tumble(duration)


func play_pickup() -> void:
	_animator.play_pickup()


func set_cosmetic_visible(slot: StringName, cosmetic_visible: bool) -> void:
	var node: Node3D = _meshes.get(slot, null) as Node3D
	if node != null:
		node.visible = cosmetic_visible
	else:
		push_error("WizardVisual: slot cosmetico '%s' ausente no asset" % slot)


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
	if _emblem != null:
		WizardPalette.set_emblem_variant(_emblem, _variant)
	if _model != null:
		_apply_model_variant()
	else:
		for material: StandardMaterial3D in _greybox_tint_materials:
			material.albedo_color = WizardPalette.variant_color(_variant)


func _fail_asset(reason: String) -> void:
	_asset_failed = true
	push_error("WizardVisual: FALHA DE ASSET - %s. Greybox de emergencia "
		% reason + "ativo; o mago final NAO esta em cena.")
	_build_greybox()


func _build_model() -> void:
	# No file check before load(): an exported game ships only the imported copy,
	# so the .glb itself is never found there.
	var scene: PackedScene = load(MODEL_PATH) as PackedScene
	if scene == null:
		_fail_asset("%s nao carregou (ausente ou corrompido?)" % MODEL_PATH)
		return
	_model = scene.instantiate() as Node3D
	_model.name = "WizardModel"
	add_child(_model)
	_skeleton = _model.find_child("Skeleton3D", true, false) as Skeleton3D
	if _skeleton == null:
		remove_child(_model)
		_model.free()
		_model = null
		_fail_asset("GLB sem Skeleton3D (contrato de rig violado)")
		return
	for slot: StringName in [SLOT_HAT, SLOT_BEARD]:
		var piece: MeshInstance3D = _skeleton.get_node_or_null(
			String(slot)) as MeshInstance3D
		if piece == null:
			push_error("WizardVisual: peca destacavel '%s' ausente no GLB; "
				% slot + "cosmetico/tombo dessa peca esta quebrado")
		_meshes[slot] = piece
		_templates[slot] = _make_detached_template(piece)
	# Templates ocultos na arvore: fora dela, free() gerava ERROR headless.
	for template: Node in _templates.values():
		var wrapper: Node3D = template as Node3D
		if wrapper != null and wrapper.get_parent() == null:
			wrapper.visible = false
			add_child(wrapper)
	_build_emblem()
	_animator.setup(_skeleton, get_path_to(_skeleton))
	add_child(SquashStretch.new(_model, _animator))
	_life_rig = WizardLifeRig.new()
	add_child(_life_rig)
	_life_rig.setup(_skeleton, float(get_instance_id() % 628) / 100.0)
	if _variant != 0:
		_apply_model_variant()


func _build_emblem() -> void:
	if _skeleton.find_bone(String(EMBLEM_BONE)) < 0:
		push_error("WizardVisual: osso '%s' ausente; emblema de costas "
			% EMBLEM_BONE + "sem ancoragem (identidade de costas quebrada)")
		return
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.name = "BackEmblemAttachment"
	attachment.bone_name = EMBLEM_BONE
	_skeleton.add_child(attachment)
	_emblem = WizardPalette.build_back_emblem()
	_emblem.position = EMBLEM_OFFSET
	_emblem.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
	attachment.add_child(_emblem)
	WizardPalette.set_emblem_variant(_emblem, _variant)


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


func _collect_variant_targets() -> void:
	# Uma vez so: trocar de variante depois e so setar overrides (sem
	# varrer a arvore nem reler materiais a cada troca).
	_variant_meshes.clear()
	_variant_surfaces.clear()
	_variant_bases.clear()
	_variant_materials.clear()
	var targets: Array[Node] = _model.find_children("*", "MeshInstance3D", true, false)
	for template: Node in _templates.values():
		if template != null:
			targets.append_array(
				template.find_children("*", "MeshInstance3D", true, false))
	for child: Node in targets:
		var mesh_instance: MeshInstance3D = child as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		if _emblem != null and _emblem.is_ancestor_of(mesh_instance):
			continue
		for surface: int in mesh_instance.mesh.get_surface_count():
			var standard: StandardMaterial3D = mesh_instance.mesh.surface_get_material(surface) as StandardMaterial3D

			if standard == null or standard.albedo_texture == null:
				continue
			_variant_meshes.append(mesh_instance)
			_variant_surfaces.append(surface)
			_variant_bases.append(standard)
			var ready: Array[Material] = [null]
			for variant: int in range(1, WizardPalette.VARIANT_COUNT):
				ready.append(WizardPalette.variant_material(standard, variant))
			_variant_materials.append(ready)


func _apply_model_variant() -> void:
	if _variant_meshes.is_empty():
		_collect_variant_targets()
	for index: int in _variant_meshes.size():
		var ready: Array[Material] = _variant_materials[index] as Array[Material]
		_variant_meshes[index].set_surface_override_material(
			_variant_surfaces[index], ready[_variant])
	if _variant != 0 and _variant_meshes.is_empty():
		push_error("WizardVisual: variante %s nao alcancou nenhuma "
			% WizardPalette.variant_name(_variant)
			+ "superficie com atlas; mago ficaria identico ao P1")


func _build_greybox() -> void:
	var built: Dictionary = WizardGreybox.build(self, _variant)
	_meshes = built["meshes"] as Dictionary
	_templates = built["templates"] as Dictionary
	_sockets = built["sockets"] as Dictionary
	_greybox_tint_materials = built["tint_materials"] as Array[StandardMaterial3D]
	_emblem = built["emblem"] as Node3D

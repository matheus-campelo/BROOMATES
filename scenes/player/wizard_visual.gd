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
## Within the outline of the rest of the wizard, where a shadow of their own adds nothing
## and would cost up to sixteen draw calls (docs/CONTRACTS.md section 10).
const INSIDE: Array[String] = ["belly", "eyes", "nose_mouth"]
# Costas do manto (AABB do robe: z max ~0.29, peito em y~0.82).
const EMBLEM_OFFSET: Vector3 = Vector3(0.0, -0.01, 0.305)

## Every wizard uses the same model. Read its geometry back only once, not on each join.
static var _body_shadow: ArrayMesh

var _model: Node3D = null
var _skeleton: Skeleton3D = null
var _greybox_tint_materials: Array[StandardMaterial3D] = []
var _emblem: Node3D = null
var _variant_meshes: Array[MeshInstance3D] = []
var _variant_surfaces: Array[int] = []
var _variant_bases: Array[StandardMaterial3D] = []
var _variant_materials: Array = []  # por alvo: [null, P2, P3, P4] prontos
var _variant: int = 0
var _asset_failed: bool = false
var _life_rig: WizardLifeRig = null
var _face: WizardFace = null
## Only once in the tree: a wizard that never enters it would leave this one behind.
@onready var _worn: WornPieces = WornPieces.new()
@onready var _animator: WizardAnimator = $AnimationPlayer


func _ready() -> void:
	add_child(_worn)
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
		_face.feed(delta, grounded, vertical_velocity, hold_weight == 2, tumbled, seated)


## How far over its usual height the item in these hands is.
func reach(over_m: float) -> void:
	if _life_rig != null:
		_life_rig.reach(over_m)


func play_tumble(duration: float) -> void:
	_animator.play_tumble(duration)


func play_pickup() -> void:
	_animator.play_pickup()


func set_cosmetic_visible(slot: StringName, cosmetic_visible: bool) -> void:
	_worn.set_shown(slot, cosmetic_visible)


func is_cosmetic_visible(slot: StringName) -> bool:
	return _worn.is_shown(slot)


func get_cosmetic_template(slot: StringName) -> Node3D:
	return _worn.loose_copy(slot)


func get_cosmetic_spawn_position(slot: StringName) -> Vector3:
	return _worn.place_of(slot)


func wear(slot: StringName, cosmetic: CosmeticData) -> void:
	_worn.wear(slot, cosmetic)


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
		% reason + "ativo; o mago final NAO esta em cena.") # untranslated: log
	_build_greybox()


func _build_model() -> void:
	# No file check before load(): an exported game ships only the imported copy,
	# so the .glb itself is never found there.
	var scene: PackedScene = load(MODEL_PATH) as PackedScene
	if scene == null:
		_fail_asset("%s nao carregou (ausente ou corrompido?)" % MODEL_PATH) # untranslated: log
		return
	_model = scene.instantiate() as Node3D
	_model.name = "WizardModel"
	add_child(_model)
	_skeleton = _model.find_child("Skeleton3D", true, false) as Skeleton3D
	if _skeleton == null:
		remove_child(_model)
		_model.free()
		_model = null
		_fail_asset("GLB sem Skeleton3D (contrato de rig violado)") # untranslated: log
		return
	_worn.take_from_model(_skeleton)
	for part: String in INSIDE:
		(_skeleton.get_node(part) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_build_body_shadow()
	_build_emblem()
	_animator.setup(_skeleton, get_path_to(_skeleton))
	add_child(SquashStretch.new(_model, _animator))
	_life_rig = WizardLifeRig.new()
	add_child(_life_rig)
	_life_rig.setup(_skeleton, float(get_instance_id() % 628) / 100.0)
	_face = WizardFace.new(_skeleton)
	if _variant != 0:
		_apply_model_variant()


## Keep the atlas and its variants on the visible parts. Only their shadows can share a
## surface, and only where bones alone move them: the face morphs and the hat and beard fly off.
func _build_body_shadow() -> void:
	var body: Array[MeshInstance3D] = []
	for part: MeshInstance3D in _skeleton.find_children("*", "MeshInstance3D", false, false):
		if part.name in WornPieces.BONES or part.get_blend_shape_count() > 0 \
				or part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		body.append(part)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if body.is_empty():
		return
	var shadow: MeshInstance3D = MeshMerge.add_bent(_skeleton, body,
			GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, 0.0, _body_shadow)
	shadow.name = &"BodyShadow"
	_body_shadow = shadow.mesh as ArrayMesh


func _build_emblem() -> void:
	if _skeleton.find_bone(String(EMBLEM_BONE)) < 0:
		push_error("WizardVisual: osso '%s' ausente; emblema de costas "
			% EMBLEM_BONE + "sem ancoragem (identidade de costas quebrada)") # untranslated: log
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


func _collect_variant_targets() -> void:
	# Uma vez so: trocar de variante depois e so setar overrides (sem
	# varrer a arvore nem reler materiais a cada troca).
	_variant_meshes.clear()
	_variant_surfaces.clear()
	_variant_bases.clear()
	_variant_materials.clear()
	var targets: Array[Node] = _model.find_children("*", "MeshInstance3D", true, false)
	for copy: Node in _worn.own_loose_copies():
		targets.append_array(copy.find_children("*", "MeshInstance3D", true, false))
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
		WizardPalette.set_hat_variant(_variant_meshes[index], _variant)
	if _variant != 0 and _variant_meshes.is_empty():
		push_error("WizardVisual: variante %s nao alcancou nenhuma "
			% WizardPalette.variant_name(_variant)
			+ "superficie com atlas; mago ficaria identico ao P1") # untranslated: log


func _build_greybox() -> void:
	var built: Dictionary = WizardGreybox.build(self, _variant)
	_worn.take_from_greybox(built["meshes"], built["templates"], built["sockets"])
	_greybox_tint_materials = built["tint_materials"] as Array[StandardMaterial3D]
	_emblem = built["emblem"] as Node3D

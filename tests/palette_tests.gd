class_name PaletteTests
extends RefCounted
## Palette atlas on the reference props, the arena floor and the special materials:
## no tone bleeds into another at 25 m, and what is matte has a roughness of 0.70
## to 0.92 (docs/PROGRESS.md, M2.7a and M2.7b).

const ATLAS: Texture2D = preload("res://assets/materials/palette_atlas.png")
## The third mipmap puts 8 texels in a pixel. At 25 m, in 1080p, that is a flat
## band of the atlas painted across 14 cm, or four pixels.
const FARTHEST_LEVEL: int = 3
const REFERENCES: Array[NodePath] = [
	^"GreyboxFloor/FloorMainMesh",
	^"ReferenceCrate/MeshInstance3D",
	^"ReferenceBarrel/MeshInstance3D",
	^"ReferenceBall/MeshInstance3D",
]
const TOY_MATERIALS: Array[Material] = [
	preload("res://assets/materials/toy_matte_base.tres"),
	preload("res://assets/materials/triplanar_noise.tres"),
	preload("res://assets/materials/emissive_arcane.tres"),
	preload("res://assets/materials/wood_honey.tres"),
	preload("res://assets/materials/wood_honey_light.tres"),
	preload("res://assets/materials/wood_honey_dark.tres"),
	preload("res://assets/materials/neon_coral.tres"),
	preload("res://assets/materials/neon_mint.tres"),
	preload("res://assets/materials/window_glow.tres"),
	preload("res://assets/materials/rift_shadow.tres"),
]
## Glass and acid shine, so the matte roughness is not for them.
const SHINY_MATERIALS: Array[Material] = [
	preload("res://assets/materials/glass_stylized.tres"),
	preload("res://assets/materials/acid_puddle.tres"),
]
const MATERIALS: String = "res://assets/materials/"
const MODELS: String = "res://assets/models/"
## The winch, and the buckles of the cosmetics and of the wizard.
const METALS: Array[String] = ["Mat_Toy_Steel", "mat_palette_metal", "mat_wizard_metal"]

var passed: int = 0
var failed: int = 0
var _levels: Array[Image] = []


func run(world: Node3D) -> void:
	_read_levels()
	_assert_true(_levels.size() > FARTHEST_LEVEL, "Palette atlas is imported with mipmaps")
	if _levels.size() <= FARTHEST_LEVEL:
		return
	for path: NodePath in REFERENCES:
		var mesh: MeshInstance3D = world.get_node_or_null(path) as MeshInstance3D
		_assert_true(mesh != null and _uses_atlas(mesh.material_override),
			"%s takes its colours from the palette atlas" % path)
	var materials: Array[Material] = TOY_MATERIALS.duplicate()
	for node: Node in world.find_children("*", "MeshInstance3D", true, false):
		var material: Material = (node as MeshInstance3D).material_override
		# The joined pieces bring their tones in the mesh, where MeshMergeTests follows them.
		if (material != PlainPaint.MATERIAL and _uses_atlas(material) and not materials.has(material)
				and not SHINY_MATERIALS.has(material)):
			materials.append(material)
	for material: Material in materials:
		_test_points(material)
		_test_roughness(material)
	for material: Material in SHINY_MATERIALS:
		_test_points(material)
	_test_plain_materials()
	_test_models()


func _uses_atlas(material: Material) -> bool:
	if material is ShaderMaterial:
		return (material as ShaderMaterial).get_shader_parameter(&"palette_atlas") == ATLAS
	return material is StandardMaterial3D \
		and (material as StandardMaterial3D).albedo_texture == ATLAS


func _test_points(material: Material) -> void:
	var label: String = material.resource_path.get_file()
	var points: Dictionary[String, Variant] = {}
	if material is ShaderMaterial:
		var drawn: ShaderMaterial = material as ShaderMaterial
		for uniform: Dictionary in drawn.shader.get_shader_uniform_list():
			var uniform_name: String = uniform["name"]
			if uniform_name.ends_with("_tone"):
				points[uniform_name] = drawn.get_shader_parameter(uniform_name)
	elif _uses_atlas(material):
		var toy: StandardMaterial3D = material as StandardMaterial3D
		points["uv1_offset"] = Vector2(toy.uv1_offset.x, toy.uv1_offset.y)
	_assert_true(_uses_atlas(material) and not points.is_empty(), "%s points at the palette atlas" % label)
	for point: String in points:
		_assert_true(points[point] is Vector2 and _is_clean(points[point]),
			"%s: %s is one flat tone, also in the mipmaps seen at 25 m" % [label, point])


func _test_roughness(material: Material) -> void:
	var roughness: Variant = material.get(&"shader_parameter/roughness_value") \
		if material is ShaderMaterial else material.get(&"roughness")
	_assert_true(roughness is float and _is_matte(roughness),
		"%s: roughness %s is within 0.70 to 0.92" % [material.resource_path.get_file(), roughness])


## A file keeps the roughness with fewer digits than a script does.
func _is_matte(roughness: float) -> bool:
	return snappedf(roughness, 0.01) >= 0.70 and snappedf(roughness, 0.01) <= 0.92


func _test_plain_materials() -> void:
	for file: String in ResourceLoader.list_directory(MATERIALS):
		var material: StandardMaterial3D = load(MATERIALS + file) as StandardMaterial3D
		if material != null and material.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
			_test_roughness(material)
			_assert_true(material.metallic == 0.0, "%s is no metal" % file)


## Read from the files themselves, which is quicker than loading every model.
func _test_models() -> void:
	var wrong: PackedStringArray = []
	for file: String in DirAccess.get_files_at(MODELS):
		if file.get_extension() != "glb":
			continue
		var model: FileAccess = FileAccess.open(MODELS + file, FileAccess.READ)
		model.seek(12)
		var length: int = model.get_32()
		model.seek(20)
		var described: Dictionary = JSON.parse_string(model.get_buffer(length).get_string_from_utf8())
		for material: Dictionary in described.get("materials", []):
			var title: String = material["name"]
			var finish: Dictionary = material["pbrMetallicRoughness"]
			var is_metal: bool = float(finish.get("metallicFactor", 1.0)) > 0.0
			if (is_metal != (title in METALS)
					or not (title.contains("Glass") or _is_matte(finish.get("roughnessFactor", 1.0)))):
				wrong.append("%s %s" % [file, title])
	_assert_true(wrong.is_empty(), "Every model is matte, and only buckles and the winch are metal: %s" % [wrong])


func _read_levels() -> void:
	var image: Image = ATLAS.get_image()
	var size: Vector2i = image.get_size()
	for level: int in image.get_mipmap_count() + 1:
		var start: int = image.get_mipmap_offset(level)
		var end: int = image.get_data_size()
		if level < image.get_mipmap_count():
			end = image.get_mipmap_offset(level + 1)
		_levels.append(Image.create_from_data(size.x, size.y, false,
			image.get_format(), image.get_data().slice(start, end)))
		size = (size / 2).maxi(1)


## The four texels that the graphics card blends at the point, in each level.
func _is_clean(point: Vector2) -> bool:
	var tone: Color = _levels[0].get_pixelv(Vector2i(point * Vector2(_levels[0].get_size())))
	for level: int in FARTHEST_LEVEL + 1:
		var image: Image = _levels[level]
		var corner: Vector2i = Vector2i((point * Vector2(image.get_size()) - Vector2(0.5, 0.5)).floor())
		for offset: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
			if not image.get_pixelv(corner + offset).is_equal_approx(tone):
				return false
	return true


func _assert_true(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("PASS: ", label)
	else:
		failed += 1
		push_error("FAIL: " + label)

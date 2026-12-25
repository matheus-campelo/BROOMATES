class_name PlainPaint
extends RefCounted
## Which materials one single material can stand for, and what each point of a mesh brings
## for it to look the same: the plain colors, and the models painted with the palette
## (docs/CONTRACTS.md section 10). MeshMerge joins their pieces.

const MATERIAL: ShaderMaterial = preload("res://assets/materials/plain_paint.tres")
const PALETTE: Texture2D = preload("res://assets/materials/palette_atlas.png")
## The point of the palette that a color without it brings.
const NO_TONE: Vector2 = -Vector2.ONE
## The strongest glow, as in plain_paint.gdshader.
const MOST_GLOW: float = 4.0
## What the points bring, and what makes no difference on an opaque piece of flat tones.
const SHOWN: Array[StringName] = [&"albedo_color", &"roughness", &"metallic",
		&"albedo_texture", &"cull_mode", &"texture_filter", &"texture_repeat"]
const GLOW: Array[StringName] = [&"emission_enabled", &"emission", &"emission_texture",
		&"emission_operator", &"emission_energy_multiplier"]

## By instance id, of materials and of textures: holding them would leave them in use at exit.
static var _known: Dictionary[int, bool] = {}
static var _palette_hash: int = 0


static func shows(material: BaseMaterial3D) -> bool:
	var id: int = material.get_instance_id()
	if not _known.has(id):
		var bare: StandardMaterial3D = StandardMaterial3D.new()
		var shown: Array[StringName] = SHOWN + GLOW if _glows_in_its_tone(material) else SHOWN
		_known[id] = (material.albedo_texture == null or _is_palette(material.albedo_texture)) \
				and material.get_property_list().all(func(property: Dictionary) -> bool:
			var name: StringName = property["name"]
			return (not property["usage"] & PROPERTY_USAGE_STORAGE or name in shown
					or name.begins_with("resource_") or name.begins_with("metadata/")
					or material.get(name) == bare.get(name)))
	return _known[id]


static func tint_of(material: BaseMaterial3D) -> Color:
	var glow: float = material.emission_energy_multiplier if material.emission_enabled else 0.0
	return Color(material.albedo_color, 1.0 - glow / MOST_GLOW)


static func finish_of(material: BaseMaterial3D) -> Vector2:
	return Vector2(material.roughness, material.metallic)


static func _glows_in_its_tone(material: BaseMaterial3D) -> bool:
	return (material.emission_enabled and material.albedo_texture != null
			and material.emission_texture == material.albedo_texture
			and material.emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY
			and material.emission == Color.WHITE and material.albedo_color == Color.WHITE
			and material.emission_energy_multiplier <= MOST_GLOW)


## Each model brings its own copy of the palette, so only the picture tells.
static func _is_palette(texture: Texture2D) -> bool:
	var id: int = texture.get_instance_id()
	if not _known.has(id):
		if _palette_hash == 0:
			_palette_hash = _picture_hash(PALETTE)
		_known[id] = texture.get_size() == PALETTE.get_size() and _picture_hash(texture) == _palette_hash
	return _known[id]


static func _picture_hash(texture: Texture2D) -> int:
	# Without a graphics card, get_image() is the picture of the texture itself.
	var picture: Image = texture.get_image().duplicate() as Image
	if picture.is_compressed():
		picture.decompress()
	picture.clear_mipmaps()
	picture.convert(Image.FORMAT_RGB8)
	return hash(picture.get_data())

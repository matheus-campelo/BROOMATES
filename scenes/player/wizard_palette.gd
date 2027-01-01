class_name WizardPalette
extends RefCounted
## Identidade visual P1-P4 (ART_DIRECTION: azul, vermelho, amarelo, verde).
## A variante e um ShaderMaterial sobre o atlas unico P1 (GPU, custo de
## criacao <1 ms, zero textura nova): nada de hue-swap em CPU sobre 1M de
## pixels na thread principal. P1 e o atlas original (sem override).
## Cada variante tem matiz + valor proprios equalizados (Onda 3: P3
## ambar escuro/contornado e P4 verde fundo, sem o amarelo lavado nem o
## verde neon da Onda 1; escada curta P1~P2<P4<P3) e emblema de costas
## com FORMA propria (circulo/triangulo/
## losango/quadrado), p/ leitura de costas, a 25 m e daltonismo: a cor
## nunca e o unico canal de identidade entre jogadores.

const VARIANT_COUNT: int = 4
const VARIANT_NAMES: Array[String] = ["P1 azul", "P2 vermelho", "P3 amarelo", "P4 verde"] # untranslated: log
const EMBLEM_SHAPES: Array[String] = ["circulo", "triangulo", "losango", "quadrado"]
## Shape keys of the hat a wizard comes with: a silhouette for each player, which tells
## them apart from any side without the colour. Player 1 wears the hat as modelled.
const HAT_SHAPES: Array[StringName] = [&"", &"hat_needle", &"hat_flat", &"hat_rolled"]
# Matiz alvo (0..1) do manto/chapeu; -1 = atlas original P1 (teal-azul).
const TARGET_HUES: Array[float] = [-1.0, 0.0, 0.10, 0.35]
# (matiz-fonte do atlas, 0.547, vive no shader)
# Valor/saturacao proprios equalizados: o petrol do P1 tem v~0.42;
# herdar esse valor deixava tudo "manto escuro", mas amarelo/verde tem
# luminancia propria alta - escalar igual ao vermelho estoura p/ lavado
# (P3 v1.88) e neon (P4 v1.48/s1.12). P3 compensa c/ saturacao (ambar
# rico, nao pastel) e P4 desce saturacao+valor p/ verde fundo.
const SATURATION_SCALES: Array[float] = [1.0, 1.18, 1.28, 0.90]
const VALUE_SCALES: Array[float] = [1.0, 1.28, 1.55, 1.12]
# Cor viva da variante (emblema de costas, greybox, HUD futuro).
const VARIANT_COLORS: Array[Color] = [
	Color(0.20, 0.52, 0.88), Color(0.80, 0.16, 0.14),
	Color(0.82, 0.52, 0.04), Color(0.13, 0.54, 0.24),
]
const EMBLEM_CREAM: Color = Color(0.94, 0.89, 0.78)
const EMBLEM_RIM: Color = Color(0.36, 0.22, 0.12)
const EMBLEM_OUTLINE: Color = Color(0.16, 0.10, 0.06)

static var _shader: Shader = preload("res://assets/materials/wizard_variant.gdshader")
static var _material_cache: Dictionary = {}


static func variant_name(variant: int) -> String:
	return VARIANT_NAMES[clampi(variant, 0, VARIANT_COUNT - 1)]


static func variant_color(variant: int) -> Color:
	return VARIANT_COLORS[clampi(variant, 0, VARIANT_COUNT - 1)]


## What the players call each other.
static func player_name(variant: int) -> String:
	return String(TranslationServer.translate("Aprendiz %d")) % (variant + 1)


## Material da variante p/ uma superficie do atlas. P1 retorna null
## (restaura o material original). Falha de contrato e ruidosa: sem
## textura nao ha variante silenciosa identica ao P1.
static func variant_material(base: StandardMaterial3D, variant: int) -> Material:
	if variant <= 0 or variant >= VARIANT_COUNT:
		return null
	if base == null or base.albedo_texture == null:
		push_error("WizardPalette: variante %s sem atlas (base=%s); "
			% [variant_name(variant), str(base)]
			+ "superficie ficaria identica ao P1") # untranslated: log
		return null
	var path: String = base.albedo_texture.resource_path
	var key: String = "%s|%d|%.3f|%.3f" % [path, variant, base.roughness, base.metallic]
	if not path.is_empty() and _material_cache.has(key):
		return _material_cache[key] as Material
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _shader
	material.set_shader_parameter(&"albedo_texture", base.albedo_texture)
	material.set_shader_parameter(&"target_hue", TARGET_HUES[variant])
	material.set_shader_parameter(&"saturation_scale", SATURATION_SCALES[variant])
	material.set_shader_parameter(&"value_scale", VALUE_SCALES[variant])
	material.set_shader_parameter(&"roughness_value", base.roughness)
	material.set_shader_parameter(&"metallic_value", base.metallic)
	if not path.is_empty():
		_material_cache[key] = material
	return material


## Emblema de costas: disco creme costurado no manto + forma da variante.
## Filhos "Emblem0..3"; so a forma ativa fica visivel (troca instantanea).
static func build_back_emblem() -> Node3D:
	# Tris enxutos (Onda 3/4): aro e disco chato atras do creme (nao
	# torus 28x10=560 tris); 16 segmentos no aro/disco e 12 na forma
	# circular bastam a 25 m. Visivel por mago (pior variante, P1):
	# aro 80 + creme 80 + contorno 60 + forma 60 = 280 tris, margem
	# de 60 sob o teto de 340 do teste (antes 320, margem de 20).
	var root: Node3D = Node3D.new()
	root.name = "BackEmblem"
	var rim: MeshInstance3D = _emblem_mesh(CylinderMesh.new(), EMBLEM_RIM, -0.004)
	var rim_disc: CylinderMesh = rim.mesh as CylinderMesh
	rim_disc.top_radius = 0.218
	rim_disc.bottom_radius = 0.218
	rim_disc.height = 0.030
	rim_disc.radial_segments = 16
	rim_disc.rings = 1  # default 4 = 240 tris/cilindro
	rim_disc.cap_bottom = false  # verso contra o manto
	rim.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(rim)
	var backing: MeshInstance3D = _emblem_mesh(CylinderMesh.new(), EMBLEM_CREAM, 0.0)
	var disc: CylinderMesh = backing.mesh as CylinderMesh
	disc.top_radius = 0.20
	disc.bottom_radius = 0.20
	disc.height = 0.035
	disc.radial_segments = 16
	disc.rings = 1  # default 4 = 240 tris/cilindro
	disc.cap_bottom = false  # verso contra o manto
	backing.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(backing)
	for variant: int in VARIANT_COUNT:
		var shape: Node3D = _emblem_shape(variant)
		shape.name = "Emblem%d" % variant
		shape.visible = variant == 0
		root.add_child(shape)
	return root


static func set_emblem_variant(emblem: Node3D, variant: int) -> void:
	if emblem == null:
		push_error("WizardPalette: emblema de costas ausente p/ %s"
			% variant_name(variant))
		return
	for index: int in VARIANT_COUNT:
		var shape: Node3D = emblem.get_node_or_null("Emblem%d" % index) as Node3D
		if shape != null:
			shape.visible = index == variant


## Does nothing to a piece of the wizard without these shapes.
static func set_hat_variant(piece: MeshInstance3D, variant: int) -> void:
	for player: int in range(1, VARIANT_COUNT):
		var shape: int = piece.find_blend_shape_by_name(HAT_SHAPES[player])
		if shape >= 0:
			piece.set_blend_shape_value(shape, float(player == variant))


## Forma da variante sobre contorno escuro 16% maior: o amarelo (e
## qualquer cor clara) nao some no disco creme nem no ceu claro.
static func _emblem_shape(variant: int) -> Node3D:
	var holder: Node3D = Node3D.new()
	var outline: MeshInstance3D = _emblem_form(variant, EMBLEM_OUTLINE, 0.028)
	outline.name = "Outline"
	outline.scale = Vector3(1.16, 1.16, 1.0)
	holder.add_child(outline)
	var shape: MeshInstance3D = _emblem_form(variant, VARIANT_COLORS[variant], 0.035)
	shape.name = "Shape"
	holder.add_child(shape)
	return holder


static func _emblem_form(variant: int, color: Color, z_offset: float) -> MeshInstance3D:
	match variant:
		0:  # Circulo (P1 azul).
			var circle: MeshInstance3D = _emblem_mesh(CylinderMesh.new(), color, z_offset)
			var cyl: CylinderMesh = circle.mesh as CylinderMesh
			cyl.top_radius = 0.125
			cyl.bottom_radius = 0.125
			cyl.height = 0.04
			cyl.radial_segments = 12  # forma menor: 60 tris, nao 80
			cyl.rings = 1  # default 4 = 240 tris/cilindro
			cyl.cap_bottom = false  # verso contra o manto
			circle.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			return circle
		1:  # Triangulo (P2 vermelho): prisma triangular, vertice p/ cima.
			var tri: MeshInstance3D = _emblem_mesh(PrismMesh.new(), color, z_offset)
			var prism: PrismMesh = tri.mesh as PrismMesh
			prism.size = Vector3(0.29, 0.27, 0.04)
			prism.left_to_right = 0.5
			return tri
		2:  # Losango (P3 amarelo).
			var diamond: MeshInstance3D = _emblem_mesh(BoxMesh.new(), color, z_offset)
			(diamond.mesh as BoxMesh).size = Vector3(0.20, 0.20, 0.04)
			diamond.rotation_degrees = Vector3(0.0, 0.0, 45.0)
			return diamond
		_:  # Quadrado (P4 verde).
			var square: MeshInstance3D = _emblem_mesh(BoxMesh.new(), color, z_offset)
			(square.mesh as BoxMesh).size = Vector3(0.215, 0.215, 0.04)
			return square


static func _emblem_mesh(mesh: Mesh, color: Color, z_offset: float) -> MeshInstance3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = Vector3(0.0, 0.0, z_offset)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance

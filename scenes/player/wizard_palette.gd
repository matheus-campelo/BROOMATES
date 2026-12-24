class_name WizardPalette
extends RefCounted
## Variantes de cor do mago (M0.5): o atlas unico P1 (teal petrol) e
## remapeado em runtime por matiz, gerando P2/P3/P4 sem binario novo.
## So pixels no faixa teal/azul do manto+chapeu mudam; pele, creme, couro
## e dourado (matizes distantes) ficam intactos. Antecipa as 4 cores do
## M4.1c; silhueta de chapeu p/ daltonismo segue pendente la.

const VARIANT_COUNT: int = 4
# Matiz alvo (0..1) por variante; -1 = atlas original P1.
const TARGET_HUES: Array[float] = [-1.0, 0.79, 0.98, 0.36]
const SOURCE_HUE_MIN: float = 0.42
const SOURCE_HUE_MAX: float = 0.66
const SOURCE_SAT_MIN: float = 0.22

static var _cache: Dictionary = {}


static func variant_texture(base: Texture2D, variant: int) -> Texture2D:
	if base == null or variant <= 0 or variant >= VARIANT_COUNT:
		return base
	var key: String = str(base.get_instance_id()) + ":" + str(variant)
	if _cache.has(key):
		return _cache[key] as Texture2D
	var image: Image = base.get_image()
	if image == null:
		return base
	image = image.duplicate() as Image
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	var target_hue: float = TARGET_HUES[variant]
	var width: int = image.get_width()
	var height: int = image.get_height()
	for y: int in height:
		for x: int in width:
			var color: Color = image.get_pixel(x, y)
			if color.s < SOURCE_SAT_MIN:
				continue
			if color.h < SOURCE_HUE_MIN or color.h > SOURCE_HUE_MAX:
				continue
			image.set_pixel(x, y, Color.from_hsv(target_hue, color.s, color.v, color.a))
	image.generate_mipmaps()
	var texture: ImageTexture = ImageTexture.create_from_image(image)
	_cache[key] = texture
	return texture

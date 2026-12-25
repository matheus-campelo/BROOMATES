extends SceneTree
## Draws assets/materials/palette_atlas.png from the locked tones below.
## godot --headless --path . --script res://tools/palette/make_palette_atlas.gd
## Then import the project again. Positions are a contract (docs/ART_DIRECTION.md
## section 2): materials point at them, so change a colour, never its place.

const PATH: String = "res://assets/materials/palette_atlas.png"
const CELL: int = 128
## Each cell holds three flat bands of this height, with a gradient of half of it
## between them. Half a band is the margin that keeps smaller mipmaps clean.
const BAND: int = 32
## One row for each family, four tones in a row: light, base and dark.
const TONES: Array[Array] = [
	["b88049", "9e7042", "6b4729"],  # Ilha-Base: madeira mel
	["db8c61", "bd663d", "804026"],  # terracota
	["f7edd4", "eddbb8", "ccb38c"],  # creme quente
	["fad9a6", "f5bd73", "d18c47"],  # céu dourado
	["94c7b0", "5c9e85", "2e6b5e"],  # Supermercado: menta retrô
	["f7d16b", "f0b529", "b87d1a"],  # amarelo mercadinho
	["de806b", "c24d3d", "802e26"],  # vermelho promocional desbotado
	["7d968f", "63827d", "3b544d"],  # concreto/azulejo frio
	["7066a8", "3b406b", "212142"],  # Arcano/Perigo: índigo/violeta
	["fccc73", "f59e29", "b86614"],  # âmbar quente
	["ccf073", "99d12e", "5c8a1a"],  # verde ácido
	["f59478", "db5438", "942e1f"],  # coral vivo
	["75abeb", "3385e0", "1f528c"],  # Jogador: azul
	["e6665c", "cc2924", "801a17"],  # vermelho
	["ebb052", "d1850a", "855205"],  # amarelo
	["57b070", "218a3d", "145726"],  # verde
]


func _initialize() -> void:
	var image: Image = Image.create_empty(CELL * 4, CELL * 4, false, Image.FORMAT_RGB8)
	for index: int in TONES.size():
		for y: int in CELL:
			var place: Vector2i = Vector2i(index % 4 * CELL, index / 4 * CELL + y)
			image.fill_rect(Rect2i(place, Vector2i(CELL, 1)), _tone_at(TONES[index], y))
	var error: Error = image.save_png(PATH)
	print("%s: %s" % [PATH, error_string(error)])
	quit(error)


func _tone_at(tone: Array, y: int) -> Color:
	var step: float = BAND * 1.5
	var band: int = mini(int(y / step), 2)
	var color: Color = Color.html(tone[band])
	if band == 2:
		return color
	var blend: float = clampf((y + 0.5 - band * step - BAND) / (step - BAND), 0.0, 1.0)
	return color.lerp(Color.html(tone[band + 1]), blend)

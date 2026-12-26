class_name NightPoolTests
extends RefCounted
## What the draw of the loot brings over thousands of nights. Called by tests/run_tests.gd.
## Intent: docs/GDD.md 3.5, "a maioria dos 6–10 itens coletáveis vem da sucata comum
## (15–45 moedas), de forma que a média por item fique em ~35 moedas", with "1–3 por ilha"
## of the six highlights and what each of them is worth there.

const NIGHTS: int = 4000
## With this many pieces the average of a fair draw is off by less than 1 coin.
const NEAR_35: Array[float] = [33.5, 36.5]
const HIGHLIGHTS: Dictionary[StringName, int] = {
	&"golden_monitor": 320, &"golden_register": 260, &"portable_generator": 220,
	&"arcane_extinguisher": 90, &"cursed_toaster": 70, &"truck_horn": 40,
}


## The arguments of equal are (actual, expected, label).
func run(equal: Callable) -> void:
	var coins: int = 0
	var pieces: int = 0
	var sizes: Dictionary[int, bool] = {}
	var highlights: Dictionary[int, bool] = {}
	var found: Dictionary[StringName, int] = {}
	var is_scrap_cheap: bool = true
	var repeated: int = 0
	var mostly_highlights: int = 0
	for night: int in NIGHTS:
		var dice: RandomNumberGenerator = RandomNumberGenerator.new()
		dice.seed = night
		var drawn: Array[ItemData] = NightPool.draw(dice)
		var special: Array[StringName] = []
		for piece: ItemData in drawn:
			coins += piece.base_value
			if not piece.is_scrap:
				repeated += int(piece.id in special)
				special.append(piece.id)
				found[piece.id] = piece.base_value
			elif piece.base_value < 15 or piece.base_value > 45:
				is_scrap_cheap = false
		pieces += drawn.size()
		sizes[drawn.size()] = true
		highlights[special.size()] = true
		mostly_highlights += int(special.size() * 2 >= drawn.size())
	equal.call(_sorted(sizes), [6, 7, 8, 9, 10], "a night has 6 to 10 pieces of loot")
	equal.call(_sorted(highlights), [1, 2, 3], "1 to 3 of them are highlights")
	equal.call([repeated, mostly_highlights], [0, 0], "none of those twice, and most of the loot is scrap")
	equal.call(is_scrap_cheap, true, "scrap is worth 15 to 45 coins")
	equal.call(found, HIGHLIGHTS, "each of the six comes up, at the price of the design")
	var average: float = float(coins) / pieces
	equal.call(average > NEAR_35[0] and average < NEAR_35[1], true,
			"a piece is worth about 35 coins on average (%.2f)" % average)
	_test_more(equal)


## docs/CONTRACTS.md 7.11: a highlight that the night does not have, and scrap.
func _test_more(equal: Callable) -> void:
	var wrong: int = 0
	for night: int in NIGHTS:
		var dice: RandomNumberGenerator = RandomNumberGenerator.new()
		dice.seed = night
		var there: Array[ItemData] = NightPool.draw(dice)
		var added: Array[ItemData] = NightPool.more(3, there, dice)
		var special: Array[ItemData] = added.filter(func(piece: ItemData) -> bool: return not piece.is_scrap)
		wrong += int(added.size() != 3 or special.size() != 1 or special[0] in there)
	equal.call(wrong, 0, "three more pieces are a highlight that was not there and two of scrap")


func _sorted(seen: Dictionary[int, bool]) -> Array:
	var numbers: Array = seen.keys()
	numbers.sort()
	return numbers

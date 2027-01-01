class_name Coins
extends RefCounted
## How the Guild's screens and signs write an amount: 1500 is 1.500 in Portuguese.


static func text(amount: int) -> String:
	if amount < 1000:
		return str(amount)
	return String(TranslationServer.translate("%d.%03d")) % [amount / 1000, amount % 1000]


## A factor of the sale, with the decimal mark of the language: 1.5 is ×1,50.
static func times(factor: float) -> String:
	return "×" + ("%.2f" % factor).replace(".", String(TranslationServer.translate(",")))

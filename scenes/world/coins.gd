class_name Coins
extends RefCounted
## How the Guild's screens and signs write an amount: 1500 is 1.500.


static func text(amount: int) -> String:
	return "%d.%03d" % [amount / 1000, amount % 1000] if amount >= 1000 else str(amount)

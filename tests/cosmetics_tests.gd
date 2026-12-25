class_name CosmeticsTests
extends RefCounted
## The hats and beards with the prices that ship, on the game's own EconomyManager. Called
## by tests/run_tests.gd.
## Intent: the approved list of docs/CONTRACTS.md 4.3, where every number is typed from, and
## its section 7: the host decides, whatever the stand of a guest let through.


static func run(tree: SceneTree, equal: Callable) -> void:
	_test_prices(equal)
	_test_bought_once(tree.root.get_node(^"EconomyManager") as EconomyManagerNode, equal)


## Two that every wizard comes with, and one hat that no coins buy.
static func _test_prices(equal: Callable) -> void:
	var found: Dictionary[StringName, Array] = {}
	for file: String in ResourceLoader.list_directory("res://data/cosmetics"):
		if file.ends_with(".tres"):
			var cosmetic: CosmeticData = load("res://data/cosmetics/" + file) as CosmeticData
			found[cosmetic.id] = [cosmetic.slot, cosmetic.cost, not cosmetic.unlock_hint.is_empty()]
	found.sort()
	equal.call(found, {
		&"chef_hat": [&"hat", 90, false],
		&"curled_moustache": [&"beard", 50, false],
		&"full_beard": [&"beard", 0, false],
		&"leaky_bucket": [&"hat", 0, true],
		&"pointed_hat": [&"hat", 0, false],
		&"short_braid": [&"beard", 80, false],
		&"top_hat": [&"hat", 150, false],
		&"traffic_cone": [&"hat", 60, false],
	}, "hats and beards cost what was approved")


static func _test_bought_once(economy: EconomyManagerNode, equal: Callable) -> void:
	economy.cosmetics_unlocked.clear()
	economy.balance = 130
	var bought: Array = ["top_hat", "traffic_cone", "traffic_cone", "leaky_bucket"].map(
			func(id: String) -> bool:
				return economy.buy_cosmetic(load("res://data/cosmetics/%s.tres" % id) as CosmeticData))
	equal.call([bought, economy.balance, economy.cosmetics_unlocked],
			[[false, true, false, false], 70, [&"traffic_cone"]],
			"no hat without its coins, twice, or without earning the one that is earned")
	economy.cosmetics_unlocked.clear()
	economy.balance = 0

class_name PurchasePoint
extends ConfirmPoint
## Something that the group buys with its coins: the first press asks again, with what
## would be left and what the quota needs.

@onready var _economy: EconomyManagerNode = get_node(^"/root/EconomyManager")


## False while the group does not have the coins. what comes with its article.
func offer_purchase(what: String, cost: int) -> bool:
	var left: int = _economy.balance - cost
	if left < 0:
		offer(tr("Faltam %s moedas para %s") % [Coins.text(-left), what], "")
	else:
		offer(tr("[{grab_interact}] Comprar %s · %s moedas") % [what, Coins.text(cost)],
				tr("[{grab_interact}] de novo compra: sobram %s, a cota pede %s") % [Coins.text(left),
				Coins.text(_economy.quota + _economy.inspection_fee())])
	return left >= 0

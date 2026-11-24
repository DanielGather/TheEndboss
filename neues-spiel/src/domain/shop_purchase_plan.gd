class_name ShopPurchasePlan
extends Outcome
## Erfolg von `ShopPurchase.plan_purchase`: Diese Ware darf gekauft werden.

## Die gekaufte Ware.
var offer: ShopOfferDef
## Der Besitz mit der Ware (bei einem Verbrauchsgut unverändert).
var holdings_after: ItemHoldings
## Der Bestand an Verbrauchsgütern mit der Ware.
var consumables_after: Dictionary[String, int] = {}


func _init() -> void:
	super(true, "", "")


static func create(
	bought_offer: ShopOfferDef, holdings: ItemHoldings, consumables: Dictionary[String, int]
) -> ShopPurchasePlan:
	var plan := ShopPurchasePlan.new()
	plan.offer = bought_offer
	plan.holdings_after = holdings
	plan.consumables_after = consumables
	return plan

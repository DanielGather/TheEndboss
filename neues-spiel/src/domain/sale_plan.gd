class_name SalePlan
extends Outcome
## Erfolg von `ItemSale.plan_sale`: Diese Stücke dürfen verkauft werden.

## Die verkauften Instanzen, ohne Doppelte.
var instance_ids: Array[String] = []
## Das Gold für alle zusammen.
var gold_amount: int = 0


func _init() -> void:
	super(true, "", "")


static func create(sold_ids: Array[String], gold: int) -> SalePlan:
	assert(gold > 0, "Ein Verkauf bringt immer Gold: %d" % gold)
	var plan := SalePlan.new()
	plan.instance_ids = sold_ids
	plan.gold_amount = gold
	return plan

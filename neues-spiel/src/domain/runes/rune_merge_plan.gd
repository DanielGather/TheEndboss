class_name RuneMergePlan
extends Outcome
## Erfolg von `RuneMerge.plan_merge`: der Besitz danach und die entstandene Rune.

## Der Besitz danach (Runen und Barren abgezogen, die neue Rune abgelegt).
var holdings_after: ItemHoldings
## Die Item-ID der entstandenen Rune.
var result_item_id: String


func _init() -> void:
	super(true, "", "")


static func create(holdings: ItemHoldings, item_id: String) -> RuneMergePlan:
	var plan := RuneMergePlan.new()
	plan.holdings_after = holdings
	plan.result_item_id = item_id
	return plan

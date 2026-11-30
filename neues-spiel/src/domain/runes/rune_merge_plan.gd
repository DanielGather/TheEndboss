class_name RuneMergePlan
extends Outcome
## Erfolg von `RuneMerge.plan_merge`: der Besitz danach, die entstandene Rune und die Juwelier-EP.

## Der Besitz danach (Runen und Barren abgezogen, die neue Rune abgelegt).
var holdings_after: ItemHoldings
## Die Item-ID der entstandenen Rune.
var result_item_id: String
## Die Juwelier-EP für das Verschmelzen.
var xp_reward: int


func _init() -> void:
	super(true, "", "")


static func create(holdings: ItemHoldings, item_id: String, xp: int) -> RuneMergePlan:
	var plan := RuneMergePlan.new()
	plan.holdings_after = holdings
	plan.result_item_id = item_id
	plan.xp_reward = xp
	return plan

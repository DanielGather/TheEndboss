class_name RuneDismantlePlan
extends Outcome
## Erfolg von `RuneDismantle.plan_dismantle`: der Besitz danach und die entstandene Schwarzglut.

## Der Besitz danach (Rune abgezogen, Schwarzglut abgelegt).
var holdings_after: ItemHoldings
## Die Item-ID der entstandenen Schwarzglut.
var result_item_id: String
## Wie viel Schwarzglut entstanden ist.
var result_quantity: int
## Die verderbten Runen danach (ohne das zerlegte Stück); `null` beim Zerlegen einer gewöhnlichen
## Rune, dort ändern sie sich nicht.
var corrupted_runes_after: CorruptedRunes = null


func _init() -> void:
	super(true, "", "")


static func create(
	holdings: ItemHoldings, item_id: String, quantity: int, corrupted_after: CorruptedRunes = null
) -> RuneDismantlePlan:
	var plan := RuneDismantlePlan.new()
	plan.corrupted_runes_after = corrupted_after
	plan.holdings_after = holdings
	plan.result_item_id = item_id
	plan.result_quantity = quantity
	return plan

class_name EssenceMergePlan
extends Outcome
## Erfolg von `EssenceMerge.plan_merge` und `plan_merge_all`: der Besitz danach und was entstanden
## ist. `GameState` übernimmt `holdings_after`.

## Der Besitz nach dem Zusammenführen. Der Besitz im Eingang bleibt unverändert.
var holdings_after: ItemHoldings
## Was entstanden ist: Item-ID der größeren Essenz -> Stückzahl.
var created_counts: Dictionary[String, int] = {}


func _init() -> void:
	super(true, "", "")


static func create(
	holdings_result: ItemHoldings, created: Dictionary[String, int]
) -> EssenceMergePlan:
	assert(holdings_result != null, "Ein Plan braucht den Besitz nach dem Zusammenführen.")
	assert(not created.is_empty(), "Ein Plan führt mindestens ein Paar zusammen.")
	var plan := EssenceMergePlan.new()
	plan.holdings_after = holdings_result
	plan.created_counts = created
	return plan

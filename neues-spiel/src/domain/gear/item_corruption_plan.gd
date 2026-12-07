class_name ItemCorruptionPlan
extends ReforgePlan
## Erfolg beim Verderben eines Stücks (`ItemCorruption.plan_corrupt`): ein `ReforgePlan` (Stück
## vorher und nachher, Besitz ohne die Schwarzglut), dazu der Ausgang und welcher Affix-Platz
## betroffen ist. `ItemReforge.apply` übernimmt ihn wie jeden Schritt der Werkbank; die Werkbank
## spielt mit `result` und `changed_index` das Schauspiel des Ausgangs.

## Der Ausgang.
var result: ItemCorruption.Result = ItemCorruption.Result.NOTHING
## Der betroffene Platz in `affixes` (Dritter Affix: in `affixes_after`; Umbruch und Zerfall: in
## `affixes_before`), -1 bei Überladen (alle Plätze) und Nichts.
var changed_index: int = -1


static func create_corruption(
	piece_instance_id: String,
	holdings: ItemHoldings,
	before: ItemAffixes,
	after: ItemAffixes,
	rolled_result: ItemCorruption.Result,
	affix_index: int
) -> ItemCorruptionPlan:
	var plan := ItemCorruptionPlan.new()
	plan.instance_id = piece_instance_id
	plan.holdings_after = holdings
	plan.affixes_before = before
	plan.affixes_after = after
	plan.result = rolled_result
	plan.changed_index = affix_index
	return plan

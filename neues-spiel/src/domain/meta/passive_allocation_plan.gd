class_name PassiveAllocationPlan
extends Outcome
## Erfolg beim Vergeben oder Zurücknehmen eines Knotens des Passivbaums (`PassiveAllocation`): die
## vergebenen Knoten danach. Wer den Plan ausführt, übernimmt `allocated_ids` und speichert.

## Die vergebenen Knoten danach (ohne den Start, der immer vergeben ist).
var allocated_ids: PackedStringArray


func _init() -> void:
	super(true, "", "")


static func create(new_allocated_ids: PackedStringArray) -> PassiveAllocationPlan:
	var plan := PassiveAllocationPlan.new()
	plan.allocated_ids = new_allocated_ids
	return plan

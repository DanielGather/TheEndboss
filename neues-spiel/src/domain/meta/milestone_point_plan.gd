class_name MilestonePointPlan
extends Outcome
## Erfolg beim Verteilen oder Zurücknehmen eines Meilenstein-Punkts (`MilestonePoints`): der neue
## Fortschritt. Wer den Plan ausführt, übernimmt `state` und speichert.

## Der Fortschritt danach.
var state: MetaProgressionState


func _init() -> void:
	super(true, "", "")


static func create(new_state: MetaProgressionState) -> MilestonePointPlan:
	var plan := MilestonePointPlan.new()
	plan.state = new_state
	return plan

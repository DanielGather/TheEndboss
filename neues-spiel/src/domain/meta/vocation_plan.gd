class_name VocationPlan
extends Outcome
## Erfolg beim Wählen, Vergeben, Zurücknehmen oder Wechseln einer Berufung (`VocationAllocation`):
## der Stand danach und was es an Schwarzglut kostet. Wer den Plan ausführt, nimmt die Schwarzglut
## aus dem Besitz, übernimmt `vocation_after` und speichert.

## Der Stand der Berufung danach.
var vocation_after: VocationState
## So viel Schwarzglut kostet der Schritt (nur der Wechsel kostet etwas).
var black_ember_cost: int = 0


func _init() -> void:
	super(true, "", "")


static func create(state_after: VocationState, cost: int = 0) -> VocationPlan:
	var plan := VocationPlan.new()
	plan.vocation_after = state_after
	plan.black_ember_cost = cost
	return plan

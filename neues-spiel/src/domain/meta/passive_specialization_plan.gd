class_name PassiveSpecializationPlan
extends Outcome
## Erfolg beim Wählen einer Meisterschaft (`PassiveSpecializations.plan_choose`): die Wahlen danach
## (Thema -> Meisterschaft). Wer den Plan ausführt, übernimmt `choices_after` und speichert.

## Die Wahlen danach (Kennung des Themas -> Kennung der Meisterschaft).
var choices_after: Dictionary[String, String] = {}


func _init() -> void:
	super(true, "", "")


static func create(choices: Dictionary[String, String]) -> PassiveSpecializationPlan:
	var plan := PassiveSpecializationPlan.new()
	plan.choices_after = choices.duplicate()
	return plan

class_name StaffTraitDuplicateSupport
extends StaffTraitDef
## Stabeigenschaft „Resonanz“ (PRD 4.4): Dieselbe Unterstützungs-Rune darf mehrfach in diesem Stab
## stecken; Wirkung und Preis zählen jedes Mal. Die Obergrenzen der `UpgradeLimits` gelten weiter.
## Platzhalter: {max_copies}.

@export_group("Gleiche Runen")
## Wie oft dieselbe Unterstützungs-Rune in diesem Stab stecken darf (mindestens 2). Beispiel: 2.
@export var max_copies: int = 2


func get_placeholder_values() -> Dictionary[String, String]:
	return {"max_copies": str(max_copies)}


func validate() -> Array[String]:
	var problems := validate_base()
	if max_copies < 2:
		problems.append("max_copies muss mindestens 2 sein (ist %d)." % max_copies)
	return problems

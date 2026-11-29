class_name StaffTraitFocusedProjectiles
extends StaffTraitDef
## Stabeigenschaft „Brennglas“ (PRD 4.4): Zusätzliche Geschosse aus Runen fliegen nicht im Fächer
## oder Ring, sondern nacheinander in dieselbe Richtung wie das erste. Platzhalter: {shot_delay_s}.

const MS_PER_SECOND: float = 1000.0

@export_group("Gebündelte Geschosse")
## Zeitversatz zwischen zwei gebündelten Geschossen in Millisekunden (über 0). Beispiel: 80.
@export var shot_delay_ms: float = 80.0


func get_placeholder_values() -> Dictionary[String, String]:
	return {"shot_delay_s": ("%.2f" % (shot_delay_ms / MS_PER_SECOND)).replace(".", ",")}


func validate() -> Array[String]:
	var problems := validate_base()
	problems.append_array(ConfigChecks.find_positive_problems("shot_delay_ms", shot_delay_ms))
	return problems

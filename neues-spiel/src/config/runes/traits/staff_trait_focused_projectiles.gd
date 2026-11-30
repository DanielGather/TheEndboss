class_name StaffTraitFocusedProjectiles
extends StaffTraitDef
## Stabeigenschaft „Brennglas“ (PRD 4.4): Zusätzliche Geschosse aus Runen fliegen nicht im Fächer
## oder Ring, sondern nacheinander in dieselbe Richtung wie das erste. Weil so jedes von ihnen
## dasselbe Ziel trifft, macht jedes nur einen Teil seines Schadens (in Etappe 9 gemessen und
## eingestellt). Platzhalter: {shot_delay_s}, {extra_damage_percent}.

const MS_PER_SECOND: float = 1000.0

@export_group("Gebündelte Geschosse")
## Zeitversatz zwischen zwei gebündelten Geschossen in Millisekunden (über 0). Beispiel: 80.
@export var shot_delay_ms: float = 80.0
## So viel von seinem Schaden macht ein gebündeltes zusätzliches Geschoss, in Prozent (über 0,
## höchstens 100). Das erste Geschoss ist davon nicht betroffen. Beispiel: 35.
@export var extra_damage_percent: float = 100.0


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"shot_delay_s": ("%.2f" % (shot_delay_ms / MS_PER_SECOND)).replace(".", ","),
		"extra_damage_percent": str(roundi(extra_damage_percent)),
	}


func validate() -> Array[String]:
	var problems := validate_base()
	problems.append_array(ConfigChecks.find_positive_problems("shot_delay_ms", shot_delay_ms))
	if extra_damage_percent <= 0.0 or extra_damage_percent > 100.0:
		problems.append(
			(
				"extra_damage_percent muss über 0 und höchstens 100 sein (ist %s)."
				% extra_damage_percent
			)
		)
	return problems

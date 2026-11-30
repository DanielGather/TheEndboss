class_name StaffTraitVolley
extends StaffTraitDef
## Stabeigenschaft „Salve“ (PRD 4.4): Der Stab schießt nicht gleichmäßig. Er gibt mehrere Schüsse in
## schneller Folge ab und lädt danach entsprechend länger; im Mittel bleibt die Zahl der Schüsse
## gleich. Die Schüsse einer Salve machen mehr Schaden. Platzhalter: {shots_per_volley},
## {shot_interval_s}, {damage_bonus_percent}.

const MS_PER_SECOND: float = 1000.0

@export_group("Salve")
## Schüsse je Salve (mindestens 2). Beispiel: 3.
@export var shots_per_volley: int = 3
## Abstand zwischen zwei Schüssen einer Salve in Millisekunden (über 0). Beispiel: 120.
@export var shot_interval_ms: float = 120.0
## Mehr Schaden für jeden Schuss einer Salve in Prozent (ab 0). Beispiel: 15.
@export var damage_bonus_percent: float = 15.0


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"shots_per_volley": str(shots_per_volley),
		"shot_interval_s": ("%.2f" % (shot_interval_ms / MS_PER_SECOND)).replace(".", ","),
		"damage_bonus_percent": str(roundi(damage_bonus_percent)),
	}


func validate() -> Array[String]:
	var problems := validate_base()
	if shots_per_volley < 2:
		problems.append("shots_per_volley muss mindestens 2 sein (ist %d)." % shots_per_volley)
	problems.append_array(ConfigChecks.find_positive_problems("shot_interval_ms", shot_interval_ms))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("damage_bonus_percent", damage_bonus_percent)
	)
	return problems

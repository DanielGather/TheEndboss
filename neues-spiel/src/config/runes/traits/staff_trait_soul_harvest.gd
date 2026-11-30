class_name StaffTraitSoulHarvest
extends StaffTraitDef
## Stabeigenschaft „Seelenernte“ (Daniel, 30.11.2026): Jeder Kill im Dungeon gibt für eine Zeit
## mehr Schaden, mehrfach gestapelt; im Boss-Kampf zählt stattdessen jeder Treffer der Fertigkeit.
## Jeder Stapel läuft für sich ab (`SoulHarvestStacks`). Platzhalter: {damage_percent},
## {duration_s}, {max_stacks}.

@export_group("Seelenernte")
## Zuschlag auf den Schaden je Stapel in Prozent (größer als 0). Beispiel: 2.
@export var damage_percent_per_stack: float = 2.0
## So lange hält ein Stapel, in Sekunden (größer als 0). Beispiel: 4.
@export var duration_s: float = 4.0
## Höchste Zahl an Stapeln (mindestens 1). Beispiel: 10.
@export var max_stacks: int = 10


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"damage_percent": UpgradeStrengthTexts.format_number(damage_percent_per_stack),
		"duration_s": UpgradeStrengthTexts.format_number(duration_s),
		"max_stacks": str(max_stacks),
	}


func validate() -> Array[String]:
	var problems := validate_base()
	problems.append_array(
		ConfigChecks.find_positive_problems("damage_percent_per_stack", damage_percent_per_stack)
	)
	problems.append_array(ConfigChecks.find_positive_problems("duration_s", duration_s))
	if max_stacks < 1:
		problems.append("max_stacks muss mindestens 1 sein (ist %d)." % max_stacks)
	return problems

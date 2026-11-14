class_name EmberHeartEffectDef
extends ArtworkEffectDef
## Glutherz (PRD Schmiede-Kunstwerke 3, Runde 2): Ein getöteter Gegner lässt mit einer Chance einen
## Funken fallen, der zur Figur fliegt und sie beim Ankommen um einen Anteil ihres vollen Lebens
## heilt. Platzhalter: {chance_percent}, {heal_percent}.

@export_group("Funken")
## Chance je Kill, dass ein Funke entsteht, 0 bis 1. Beispiel: 0,25 = 25 %.
@export var drop_chance: float = 0.25
## Heilung je Funke in Prozent des vollen Lebens (größer als 0). Beispiel: 3.
@export var heal_percent: float = 3.0
## So schnell fliegt ein Funke zur Figur, in Einheiten je Sekunde (größer als 0). Beispiel: 520.
@export var spark_speed: float = 520.0
## So nah muss der Funke der Figur kommen, um anzukommen, in Einheiten (größer als 0). Beispiel: 20.
@export var catch_radius: float = 20.0

@export_group("Optik")
## Farbe der Funken.
@export var spark_color: Color = Color(1.0, 0.4, 0.3, 1.0)
## Radius eines Funken in Einheiten (größer als 0). Beispiel: 7.
@export var spark_radius: float = 7.0


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"chance_percent": UpgradeStrengthTexts.format_number(drop_chance * 100.0),
		"heal_percent": UpgradeStrengthTexts.format_number(heal_percent),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["chance_percent", "heal_percent"])


func validate() -> Array[String]:
	var problems := validate_base()
	problems.append_array(ConfigChecks.find_range_problems("drop_chance", drop_chance, 0.0, 1.0))
	for value_name: String in ["heal_percent", "spark_speed", "catch_radius", "spark_radius"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	return problems

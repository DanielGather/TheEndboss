class_name TeleportEffect
extends AffixEffect
## Der Affix "Teleportierend" (eigener Affix, nicht im PRD): In Abständen springt der Elite in die
## Nähe der Figur. Vorher zeigt ein Kreis am Landepunkt, wohin er springt.

@export_group("Sprung")
## Abstand zwischen zwei Sprüngen in Sekunden (größer als 0); gilt ab dem Spawn. Beispiel: 6.
@export var interval_sec: float = 6.0
## Wie lange der Landepunkt vor dem Sprung zu sehen ist, in Millisekunden (größer als 0).
## Beispiel: 600.
@export var telegraph_ms: float = 600.0
## Abstand des Landepunkts zur Figur in Einheiten (mindestens 0). Beispiel: 250.
@export var landing_distance_px: float = 250.0

@export_group("Darstellung")
## Radius des Kreises am Landepunkt in Einheiten (größer als 0). Beispiel: 40.
@export var marker_radius_px: float = 40.0
## Breite seines Rands in Einheiten (größer als 0). Beispiel: 3.
@export var marker_width_px: float = 3.0
## Deckkraft der Füllung, von 0 bis 1. Beispiel: 0.2.
@export_range(0.0, 1.0, 0.01) var marker_fill_alpha: float = 0.2
## Wie viele Segmente der Rand hat (mindestens 8). Beispiel: 32.
@export var arc_points: int = 32


func create_runtime(_enemy_hp: float, affix_color: Color) -> AffixRuntime:
	return TeleportRuntime.create(self, affix_color)


func get_description_values() -> Dictionary[String, String]:
	return {"sekunden": UpgradeStrengthTexts.format_number(interval_sec)}


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("interval_sec", interval_sec))
	problems.append_array(ConfigChecks.find_positive_problems("telegraph_ms", telegraph_ms))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("landing_distance_px", landing_distance_px)
	)
	problems.append_array(ConfigChecks.find_positive_problems("marker_radius_px", marker_radius_px))
	problems.append_array(ConfigChecks.find_positive_problems("marker_width_px", marker_width_px))
	problems.append_array(
		ConfigChecks.find_range_problems("marker_fill_alpha", marker_fill_alpha, 0.0, 1.0)
	)
	if arc_points < 8:
		problems.append("arc_points muss mindestens 8 sein (ist %d)." % arc_points)
	return problems

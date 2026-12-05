class_name TwinFireEffectDef
extends ArtworkEffectDef
## Zwillingsfeuer (PRD Crafting-Qualität 5.2): Jeder n-te Feuerball-Schuss feuert einen zweiten
## Feuerball auf dasselbe Ziel, leicht versetzt, mit eigenem Schadens- und Krit-Wurf.
## Platzhalter: {every_nth_shot}, {angle_offset_deg}, {delay_ms}.

@export_group("Auslöser")
## Jeder wievielte Schuss einen zweiten Feuerball bekommt. 3 = jeder dritte.
@export var every_nth_shot: int = 3

@export_group("Zweiter Feuerball")
## Winkel in Grad, um den der zweite Feuerball versetzt fliegt.
@export var angle_offset_deg: float = 8.0
## Verzögerung in Millisekunden, mit der der zweite Feuerball nach dem ersten startet.
@export var delay_ms: int = 80

@export_group("Lebensraub")
## Anteil des Lebensraubs der Spielfigur, der auf den Schaden des zweiten Feuerballs wirkt
## (0 bis 1). 0.3 = 30 %.
@export var lifesteal_coefficient: float = 0.3


## Hängt am Geschoss: wirkt nur mit dem Feuerball (PRD Kettenblitz/Pulsschlag 4.4).
func needs_projectile() -> bool:
	return true


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"every_nth_shot": str(every_nth_shot),
		"angle_offset_deg": UpgradeStrengthTexts.format_number(angle_offset_deg),
		"delay_ms": str(delay_ms),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["every_nth_shot"])


func validate() -> Array[String]:
	var problems := validate_base()
	if every_nth_shot < 2:
		problems.append("every_nth_shot muss mindestens 2 sein (ist %d)." % every_nth_shot)
	problems.append_array(
		ConfigChecks.find_range_problems("angle_offset_deg", angle_offset_deg, 0.0, 90.0)
	)
	if delay_ms < 0:
		problems.append("delay_ms darf nicht negativ sein (ist %d)." % delay_ms)
	problems.append_array(
		ConfigChecks.find_range_problems("lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0)
	)
	return problems

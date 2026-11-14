class_name EmberLeapEffectDef
extends ArtworkEffectDef
## Glutsprung (PRD Schmiede-Kunstwerke 3, Runde 2): Tötet ein Feuerball einen Gegner, springt die
## Glut von dort zum nächsten Gegner in Reichweite und von dem weiter, bis zu `hop_count` Sprünge,
## jeder mit einem Anteil am Treffer-Schaden des Feuerballs. Ein Gegner wird je Kette nur einmal
## getroffen. Platzhalter: {hop_count}, {hop_range}, {damage_percent}.

@export_group("Sprünge")
## So viele Sprünge macht eine Kette höchstens (mindestens 1). Beispiel: 3.
@export var hop_count: int = 3
## So weit springt die Glut höchstens, in Einheiten (größer als 0). Beispiel: 250.
@export var hop_range: float = 250.0
## So viele Millisekunden liegen zwischen zwei Sprüngen (mindestens 0). Beispiel: 70.
@export var hop_delay_ms: float = 70.0
## So viele Ketten laufen höchstens gleichzeitig (mindestens 1; schützt vor zu vielen in Horden).
## Beispiel: 8.
@export var max_chains: int = 8

@export_group("Schaden")
## Schaden eines Sprungs in Prozent des Treffer-Schadens des Feuerballs (größer als 0).
## Beispiel: 80.
@export var damage_percent: float = 80.0
## Wie stark der Schaden Lebensraub auslöst, 0 bis 1 (1 = voll). Beispiel: 0,25.
@export var lifesteal_coefficient: float = 0.25

@export_group("Optik")
## Farbe des Glutbogens zwischen zwei Gegnern.
@export var bolt_color: Color = Color(1.0, 0.55, 0.15, 0.95)
## Breite des Bogens in Pixeln (größer als 0). Beispiel: 6.
@export var bolt_width_px: float = 6.0
## So lange bleibt ein Bogen sichtbar, in Millisekunden (größer als 0). Beispiel: 180.
@export var bolt_fade_ms: float = 180.0


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"hop_count": str(hop_count),
		"hop_range": UpgradeStrengthTexts.format_number(hop_range),
		"damage_percent": UpgradeStrengthTexts.format_number(damage_percent),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["hop_count", "damage_percent"])


func validate() -> Array[String]:
	var problems := validate_base()
	for count_name: String in ["hop_count", "max_chains"]:
		var count: int = get(count_name)
		if count < 1:
			problems.append("%s muss mindestens 1 sein (ist %d)." % [count_name, count])
	for value_name: String in ["hop_range", "damage_percent", "bolt_width_px", "bolt_fade_ms"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	problems.append_array(ConfigChecks.find_non_negative_problems("hop_delay_ms", hop_delay_ms))
	problems.append_array(
		ConfigChecks.find_range_problems("lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0)
	)
	return problems

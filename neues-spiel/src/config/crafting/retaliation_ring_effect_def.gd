class_name RetaliationRingEffectDef
extends ArtworkEffectDef
## Rachefeuer (PRD Schmiede-Kunstwerke 3): Nimmt die Figur Schaden, breitet sich um sie ein
## Feuerring aus und trifft jeden Gegner, über den er läuft, einmal. Höchstens einmal je
## `cooldown_s`. Platzhalter: {damage_percent}, {max_radius}, {cooldown_s}.

@export_group("Auslöser")
## So viele Sekunden muss nach einem Ring vergehen, bevor der nächste kommt (mindestens 0).
## Beispiel: 4.
@export var cooldown_s: float = 4.0

@export_group("Ring")
## Bis zu diesem Radius in Einheiten breitet sich der Ring aus (größer als 0). Beispiel: 220.
@export var max_radius: float = 220.0
## So viele Millisekunden braucht er bis dahin (größer als 0). Beispiel: 350.
@export var expand_ms: float = 350.0
## Schaden in Prozent des Treffer-Schadens des Feuerballs (größer als 0). Beispiel: 150.
@export var damage_percent: float = 150.0
## Wie stark der Schaden Lebensraub auslöst, 0 bis 1 (1 = voll). Beispiel: 0,5.
@export var lifesteal_coefficient: float = 0.5

@export_group("Optik")
## Farbe des Rings.
@export var ring_color: Color = Color(1.0, 0.45, 0.1, 0.85)
## Breite des Rings in Pixeln (größer als 0). Beispiel: 10.
@export var ring_width_px: float = 10.0


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"damage_percent": UpgradeStrengthTexts.format_number(damage_percent),
		"max_radius": UpgradeStrengthTexts.format_number(max_radius),
		"cooldown_s": UpgradeStrengthTexts.format_number(cooldown_s),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["damage_percent", "cooldown_s"])


func validate() -> Array[String]:
	var problems := validate_base()
	for value_name: String in ["max_radius", "expand_ms", "damage_percent", "ring_width_px"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	problems.append_array(ConfigChecks.find_non_negative_problems("cooldown_s", cooldown_s))
	problems.append_array(
		ConfigChecks.find_range_problems("lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0)
	)
	return problems

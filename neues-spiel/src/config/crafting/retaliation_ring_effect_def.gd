class_name RetaliationRingEffectDef
extends ArtworkEffectDef
## Rachefeuer (PRD Schmiede-Kunstwerke 3; Änderung mit Daniel, 14.11.2026): Fällt das Leben der
## Figur unter eine der Schwellen, breitet sich um sie ein Feuerring aus und trifft jeden Gegner,
## über den er läuft, einmal. Jede Schwelle löst einmal je Lauf aus; wer darüber heilt und wieder
## fällt, löst sie nicht noch einmal aus. Platzhalter: {damage_percent}, {max_radius},
## {thresholds}.

@export_group("Auslöser")
## Die Schwellen als Anteil am vollen Leben (je größer als 0 und kleiner als 1), jede einmal je
## Lauf. Beispiel: [0,7, 0,3] = unter 70 % und unter 30 %.
@export var trigger_below_hp_fractions: Array[float] = [0.7, 0.3]

@export_group("Ring")
## Bis zu diesem Radius in Einheiten breitet sich der Ring aus (größer als 0). Beispiel: 400.
@export var max_radius: float = 400.0
## So viele Millisekunden braucht er bis dahin (größer als 0). Beispiel: 450.
@export var expand_ms: float = 450.0
## Schaden in Prozent des Treffer-Schadens des Feuerballs (größer als 0). Beispiel: 500.
@export var damage_percent: float = 500.0
## Wie stark der Schaden Lebensraub auslöst, 0 bis 1 (1 = voll). Beispiel: 0,5.
@export var lifesteal_coefficient: float = 0.5

@export_group("Optik")
## Farbe des Rings (der hellste Rand; nach innen wird er durchsichtig).
@export var ring_color: Color = Color(1.0, 0.45, 0.1, 0.9)
## Breite des leuchtenden Rands in Pixeln (größer als 0). Beispiel: 18.
@export var ring_width_px: float = 18.0
## Funken, die beim Auslösen nach außen fliegen (mindestens 0). Beispiel: 90.
@export var burst_particle_count: int = 90
## Farbe der Funken.
@export var burst_color: Color = Color(1.0, 0.75, 0.3, 1.0)
## Wie stark die Kamera beim Auslösen wackelt, in Pixeln (mindestens 0). Beispiel: 10.
@export var shake_px: float = 10.0
## Wie lange sie wackelt, in Millisekunden (mindestens 0). Beispiel: 250.
@export var shake_ms: float = 250.0


func get_placeholder_values() -> Dictionary[String, String]:
	var threshold_texts: Array[String] = []
	for fraction in trigger_below_hp_fractions:
		threshold_texts.append("%s %%" % UpgradeStrengthTexts.format_number(fraction * 100.0))
	return {
		"damage_percent": UpgradeStrengthTexts.format_number(damage_percent),
		"max_radius": UpgradeStrengthTexts.format_number(max_radius),
		"thresholds": " und ".join(threshold_texts),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["damage_percent", "thresholds"])


func validate() -> Array[String]:
	var problems := validate_base()
	if trigger_below_hp_fractions.is_empty():
		problems.append("trigger_below_hp_fractions braucht mindestens eine Schwelle.")
	for fraction in trigger_below_hp_fractions:
		if not is_finite(fraction) or fraction <= 0.0 or fraction >= 1.0:
			problems.append(
				"trigger_below_hp_fractions: jede Schwelle zwischen 0 und 1 (ist %s)." % fraction
			)
	for value_name: String in ["max_radius", "expand_ms", "damage_percent", "ring_width_px"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	for value_name: String in ["shake_px", "shake_ms"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_non_negative_problems(value_name, value))
	if burst_particle_count < 0:
		problems.append(
			"burst_particle_count darf nicht negativ sein (ist %d)." % burst_particle_count
		)
	problems.append_array(
		ConfigChecks.find_range_problems("lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0)
	)
	return problems

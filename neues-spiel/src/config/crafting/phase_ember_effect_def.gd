class_name PhaseEmberEffectDef
extends ArtworkEffectDef
## Phasenglut (PRD Schmiede-Kunstwerke 3, Runde 3; Änderungen mit Daniel vom 15.11.2026): Blink
## hinterlässt von Start bis Ziel eine brennende Spur, am Ziel explodiert er einmal, und dort
## brennt auch der Boden. Spur und Boden treffen eine Weile in festen Takten jeden Gegner darauf.
## Wirkt nur, wo es Blink gibt (bisher der Boss-Kampf). Platzhalter: {trail_s}, {tick_s},
## {trail_damage_percent}, {explosion_damage_percent}, {explosion_radius}, {ground_radius}.

@export_group("Spur")
## So lange brennen Spur und Boden, in Millisekunden (größer als 0). Beispiel: 3000.
@export var trail_duration_ms: float = 3000.0
## Alle so viele Millisekunden treffen sie (größer als 0, höchstens die Dauer). Beispiel: 500.
@export var trail_tick_ms: float = 500.0
## So nah an der Linie muss ein Gegner sein, in Einheiten (größer als 0; sein Rand zählt).
## Beispiel: 30.
@export var trail_radius: float = 30.0
## Schaden je Takt in Prozent des Treffer-Schadens des Feuerballs (größer als 0), für Spur und
## Boden; wer auf beiden steht, wird je Takt einmal getroffen. Beispiel: 40.
@export var trail_damage_percent: float = 40.0

@export_group("Boden")
## Radius des brennenden Bodens um das Ziel des Blinks, in Einheiten (größer als 0; der Rand des
## Gegners zählt). Beispiel: 180.
@export var ground_radius: float = 180.0

@export_group("Explosion")
## Radius der Explosion am Ziel in Einheiten (größer als 0; der Rand des Gegners zählt).
## Beispiel: 180.
@export var explosion_radius: float = 180.0
## Schaden in Prozent des Treffer-Schadens des Feuerballs (größer als 0). Beispiel: 120.
@export var explosion_damage_percent: float = 120.0

@export_group("Schaden")
## Wie stark Spur, Boden und Explosion Lebensraub auslösen, 0 bis 1 (1 = voll). Beispiel: 0,25.
@export var lifesteal_coefficient: float = 0.25

@export_group("Optik")
## Farbe der Glut von Spur und Boden.
@export var trail_color: Color = Color(1.0, 0.45, 0.1, 0.85)
## Farbe der Flammen, die aus Spur und Boden steigen.
@export var flame_color: Color = Color(1.0, 0.7, 0.3, 1.0)
## Flammen je Spur (mindestens 0). Beispiel: 50.
@export var trail_flame_count: int = 50
## Flammen auf dem brennenden Boden (mindestens 0). Beispiel: 70.
@export var ground_flame_count: int = 70
## Farbe der Explosion.
@export var explosion_color: Color = Color(1.0, 0.7, 0.25, 0.95)
## So lange leuchtet die Explosion, in Millisekunden (größer als 0). Beispiel: 350.
@export var explosion_flash_ms: float = 350.0
## Funken der Explosion (mindestens 0). Beispiel: 80.
@export var explosion_particle_count: int = 80


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"trail_s": UpgradeStrengthTexts.format_number(trail_duration_ms / 1000.0),
		"tick_s": UpgradeStrengthTexts.format_number(trail_tick_ms / 1000.0),
		"trail_damage_percent": UpgradeStrengthTexts.format_number(trail_damage_percent),
		"explosion_damage_percent": UpgradeStrengthTexts.format_number(explosion_damage_percent),
		"explosion_radius": UpgradeStrengthTexts.format_number(explosion_radius),
		"ground_radius": UpgradeStrengthTexts.format_number(ground_radius),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["trail_damage_percent", "explosion_damage_percent"])


func validate() -> Array[String]:
	var problems := validate_base()
	for value_name: String in [
		"trail_duration_ms",
		"trail_tick_ms",
		"trail_radius",
		"trail_damage_percent",
		"ground_radius",
		"explosion_radius",
		"explosion_damage_percent",
		"explosion_flash_ms",
	]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	if trail_tick_ms > trail_duration_ms:
		problems.append(
			(
				"trail_tick_ms darf nicht größer als trail_duration_ms sein (%s > %s)."
				% [trail_tick_ms, trail_duration_ms]
			)
		)
	for count_name: String in [
		"trail_flame_count", "ground_flame_count", "explosion_particle_count"
	]:
		var count: int = get(count_name)
		if count < 0:
			problems.append("%s darf nicht negativ sein (ist %d)." % [count_name, count])
	problems.append_array(
		ConfigChecks.find_range_problems("lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0)
	)
	return problems

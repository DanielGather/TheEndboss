class_name EmberOrbitEffectDef
extends ArtworkEffectDef
## Glutorbit (PRD Schmiede-Kunstwerke 3): Glutsteine kreisen um die Figur. Ein Gegner, den ein Stein
## berührt, nimmt einen Anteil am Treffer-Schaden des Feuerballs, höchstens einmal je
## `hit_cooldown_ms`. Platzhalter: {stone_count}, {damage_percent}, {hit_cooldown_s}.

@export_group("Steine")
## Wie viele Steine kreisen (mindestens 1). Beispiel: 3.
@export var stone_count: int = 3
## Abstand der Steine zur Mitte der Figur in Einheiten (größer als 0). Beispiel: 140.
@export var orbit_radius: float = 140.0
## So viele Sekunden dauert eine Runde (größer als 0). Beispiel: 1,6.
@export var revolution_s: float = 1.6
## Radius eines Steins (Treffer und Bild) in Einheiten (größer als 0). Beispiel: 14.
@export var stone_radius: float = 14.0

@export_group("Schaden")
## Schaden einer Berührung in Prozent des Treffer-Schadens des Feuerballs (größer als 0). Beispiel:
## 35.
@export var damage_percent: float = 35.0
## Derselbe Gegner nimmt höchstens alle so viele Millisekunden Schaden (mindestens 0). Beispiel:
## 400.
@export var hit_cooldown_ms: float = 400.0
## Wie stark der Schaden Lebensraub auslöst, 0 bis 1 (1 = voll). Beispiel: 0,25.
@export var lifesteal_coefficient: float = 0.25

@export_group("Optik")
## Farbe der Steine.
@export var stone_color: Color = Color(1.0, 0.6, 0.2, 1.0)
## Das Glühen um jeden Stein als Vielfaches seines Radius (mindestens 1). Beispiel: 2,2.
@export var glow_scale: float = 2.2
## Funken der Glutspur je Stein gleichzeitig (mindestens 1). Beispiel: 16.
@export var trail_particle_count: int = 16


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"stone_count": str(stone_count),
		"damage_percent": UpgradeStrengthTexts.format_number(damage_percent),
		"hit_cooldown_s": UpgradeStrengthTexts.format_number(hit_cooldown_ms / 1000.0),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["stone_count", "damage_percent"])


func validate() -> Array[String]:
	var problems := validate_base()
	if stone_count < 1:
		problems.append("stone_count muss mindestens 1 sein (ist %d)." % stone_count)
	for value_name: String in ["orbit_radius", "revolution_s", "stone_radius", "damage_percent"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("hit_cooldown_ms", hit_cooldown_ms)
	)
	if glow_scale < 1.0:
		problems.append("glow_scale muss mindestens 1 sein (ist %s)." % glow_scale)
	if trail_particle_count < 1:
		problems.append(
			"trail_particle_count muss mindestens 1 sein (ist %d)." % trail_particle_count
		)
	problems.append_array(
		ConfigChecks.find_range_problems("lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0)
	)
	return problems

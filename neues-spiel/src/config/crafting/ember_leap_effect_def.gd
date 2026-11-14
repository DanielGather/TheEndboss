class_name EmberLeapEffectDef
extends ArtworkEffectDef
## Glutsprung (PRD Schmiede-Kunstwerke 3, Runde 2; Änderung mit Daniel vom 15.11.2026): Tötet ein
## Feuerball einen Gegner, fliegt von dort eine Glutkugel zum am weitesten entfernten Gegner in
## Reichweite und von dem weiter, bis zu `hop_count` Treffer, jeder mit einem Anteil am
## Treffer-Schaden des Feuerballs. Gegner auf dem Weg trifft sie nicht, und jeden Gegner nur einmal
## je Kette. Platzhalter: {hop_count}, {hop_range}, {damage_percent}.

@export_group("Sprünge")
## So viele Gegner trifft eine Kette höchstens (mindestens 1). Beispiel: 3.
@export var hop_count: int = 3
## So weit darf das nächste Ziel höchstens entfernt sein, in Einheiten (größer als 0). Gewählt wird
## das am weitesten entfernte darin. Beispiel: 600.
@export var hop_range: float = 600.0
## So schnell fliegt die Glutkugel, in Einheiten je Sekunde (größer als 0). Beispiel: 700 (wie der
## Feuerball im Dungeon).
@export var flight_speed: float = 700.0
## So viele Ketten laufen höchstens gleichzeitig (mindestens 1; schützt vor zu vielen in Horden).
## Beispiel: 8.
@export var max_chains: int = 8

@export_group("Schaden")
## Schaden eines Treffers in Prozent des Treffer-Schadens des Feuerballs (größer als 0).
## Beispiel: 80.
@export var damage_percent: float = 80.0
## Wie stark der Schaden Lebensraub auslöst, 0 bis 1 (1 = voll). Beispiel: 0,25.
@export var lifesteal_coefficient: float = 0.25

@export_group("Optik")
## Farbe der Glutkugel und ihrer Spur.
@export var ember_color: Color = Color(1.0, 0.55, 0.15, 0.95)
## Radius des hellen Kerns der Kugel in Pixeln (größer als 0). Beispiel: 6.
@export var ember_radius: float = 6.0
## So viel größer als der Kern ist das Glühen um ihn (größer als 0). Beispiel: 3.
@export var glow_scale: float = 3.0
## Funken der Spur je Kugel (mindestens 1). Beispiel: 24.
@export var trail_particle_count: int = 24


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
	for count_name: String in ["hop_count", "max_chains", "trail_particle_count"]:
		var count: int = get(count_name)
		if count < 1:
			problems.append("%s muss mindestens 1 sein (ist %d)." % [count_name, count])
	for value_name: String in [
		"hop_range", "flight_speed", "damage_percent", "ember_radius", "glow_scale"
	]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	problems.append_array(
		ConfigChecks.find_range_problems("lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0)
	)
	return problems

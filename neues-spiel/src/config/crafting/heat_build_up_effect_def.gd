class_name HeatBuildUpEffectDef
extends ArtworkEffectDef
## Hitzestau (PRD Schmiede-Kunstwerke 3): Jede Sekunde, in der die Figur keinen Schaden nimmt, macht
## sie mehr Schaden, bis zu einer Obergrenze. Ein Treffer gegen sie setzt den Stapel auf 0, und erst
## nach `restart_delay_s` baut er sich neu auf (Änderung mit Daniel, 14.11.2026). Die Figur glüht
## mit dem Stapel stärker. Platzhalter: {percent_per_s}, {max_percent}, {restart_delay_s}.

@export_group("Hitze")
## Mehr Schaden je Sekunde ohne Treffer, in Prozent (größer als 0). Beispiel: 4.
@export var percent_per_s: float = 4.0
## Höchstens so viel mehr Schaden, in Prozent (größer als 0). Beispiel: 60.
@export var max_percent: float = 60.0
## So viele Sekunden nach einem Treffer beginnt die Hitze wieder zu steigen (mindestens 0).
## Beispiel: 5.
@export var restart_delay_s: float = 5.0

@export_group("Optik")
## Farbe des Glühens um die Figur bei vollem Stapel (Alpha = Deckkraft bei vollem Stapel).
@export var glow_color: Color = Color(1.0, 0.5, 0.15, 0.55)
## Radius des Glühens um die Figur in Einheiten (größer als 0). Beispiel: 46.
@export var glow_radius: float = 46.0
## Ab diesem Anteil der vollen Hitze steigen Funken von der Figur auf (0 bis 1). Beispiel: 0,25.
@export var embers_from_fraction: float = 0.25
## Wie viele Funken gleichzeitig unterwegs sind (mindestens 1). Beispiel: 28.
@export var ember_count: int = 28
## Farbe der Funken.
@export var ember_color: Color = Color(1.0, 0.65, 0.2, 1.0)


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"percent_per_s": UpgradeStrengthTexts.format_number(percent_per_s),
		"max_percent": UpgradeStrengthTexts.format_number(max_percent),
		"restart_delay_s": UpgradeStrengthTexts.format_number(restart_delay_s),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["percent_per_s", "max_percent", "restart_delay_s"])


func validate() -> Array[String]:
	var problems := validate_base()
	for value_name: String in ["percent_per_s", "max_percent", "glow_radius"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	problems.append_array(
		ConfigChecks.find_range_problems("embers_from_fraction", embers_from_fraction, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("restart_delay_s", restart_delay_s)
	)
	if ember_count < 1:
		problems.append("ember_count muss mindestens 1 sein (ist %d)." % ember_count)
	return problems

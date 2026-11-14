class_name HeatBuildUpEffectDef
extends ArtworkEffectDef
## Hitzestau (PRD Schmiede-Kunstwerke 3): Jede Sekunde, in der die Figur keinen Schaden nimmt, macht
## sie mehr Schaden, bis zu einer Obergrenze. Ein Treffer gegen sie setzt den Stapel auf 0. Die
## Figur glüht mit dem Stapel stärker. Platzhalter: {percent_per_s}, {max_percent}.

@export_group("Hitze")
## Mehr Schaden je Sekunde ohne Treffer, in Prozent (größer als 0). Beispiel: 4.
@export var percent_per_s: float = 4.0
## Höchstens so viel mehr Schaden, in Prozent (größer als 0). Beispiel: 60.
@export var max_percent: float = 60.0

@export_group("Optik")
## Farbe des Glühens um die Figur bei vollem Stapel (Alpha = Deckkraft bei vollem Stapel).
@export var glow_color: Color = Color(1.0, 0.5, 0.15, 0.55)
## Radius des Glühens um die Figur in Einheiten (größer als 0). Beispiel: 34.
@export var glow_radius: float = 34.0


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"percent_per_s": UpgradeStrengthTexts.format_number(percent_per_s),
		"max_percent": UpgradeStrengthTexts.format_number(max_percent),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["percent_per_s", "max_percent"])


func validate() -> Array[String]:
	var problems := validate_base()
	for value_name: String in ["percent_per_s", "max_percent", "glow_radius"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	return problems

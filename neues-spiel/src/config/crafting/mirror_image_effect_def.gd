class_name MirrorImageEffectDef
extends ArtworkEffectDef
## Spiegelbild (PRD Schmiede-Kunstwerke 3, Runde 3): Beim Blink bleibt an der alten Stelle eine
## Weile ein Abbild stehen, das jeden Feuerball der Figur mit einem Anteil des Schadens auf
## denselben Zielpunkt mitschießt (Krit wie beim Original, Regel 9). Wirkt nur, wo es Blink gibt
## (bisher der Boss-Kampf, Entscheidung mit Daniel vom 15.11.2026). Platzhalter: {duration_s},
## {damage_percent}.

@export_group("Abbild")
## So lange bleibt das Abbild stehen, in Millisekunden (größer als 0). Beispiel: 3000.
@export var duration_ms: float = 3000.0
## Schaden seiner Feuerbälle in Prozent des Schadens der Figur (größer als 0). Beispiel: 50.
@export var damage_percent: float = 50.0

@export_group("Optik")
## Farbe des Abbilds (geisterhaftes Glühen).
@export var image_color: Color = Color(1.0, 0.75, 0.45, 0.55)
## Radius des Glühens in Pixeln (größer als 0). Beispiel: 46.
@export var image_radius: float = 46.0


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"duration_s": UpgradeStrengthTexts.format_number(duration_ms / 1000.0),
		"damage_percent": UpgradeStrengthTexts.format_number(damage_percent),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["duration_s", "damage_percent"])


func validate() -> Array[String]:
	var problems := validate_base()
	for value_name: String in ["duration_ms", "damage_percent", "image_radius"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	return problems

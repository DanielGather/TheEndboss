class_name AshVortexEffectDef
extends ArtworkEffectDef
## Aschenwirbel (PRD Schmiede-Kunstwerke 3, Runde 2): Trifft ein Feuerball, entsteht an dieser
## Stelle ein Wirbel, der Gegner im Umkreis eine kurze Zeit zur Mitte zieht. Danach wartet der
## Effekt `cooldown_s`. Platzhalter: {radius}, {duration_s}, {cooldown_s}.

@export_group("Wirbel")
## Radius, in dem Gegner gezogen werden, in Einheiten (größer als 0). Beispiel: 140.
@export var radius: float = 140.0
## So lange zieht der Wirbel, in Millisekunden (größer als 0). Beispiel: 400.
@export var duration_ms: float = 400.0
## So schnell werden Gegner zur Mitte gezogen, in Einheiten je Sekunde (größer als 0). Beispiel:
## 420.
@export var pull_speed: float = 420.0
## So viele Sekunden nach einem Wirbel kommt frühestens der nächste (mindestens 0). Beispiel: 2.
@export var cooldown_s: float = 2.0

@export_group("Optik")
## Farbe der Asche (Wirbel und Partikel).
@export var ash_color: Color = Color(0.85, 0.45, 0.25, 0.75)
## Partikel des Wirbels (mindestens 1). Beispiel: 36.
@export var particle_count: int = 36


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"radius": UpgradeStrengthTexts.format_number(radius),
		"duration_s": UpgradeStrengthTexts.format_number(duration_ms / 1000.0),
		"cooldown_s": UpgradeStrengthTexts.format_number(cooldown_s),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["radius", "cooldown_s"])


func validate() -> Array[String]:
	var problems := validate_base()
	for value_name: String in ["radius", "duration_ms", "pull_speed"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	problems.append_array(ConfigChecks.find_non_negative_problems("cooldown_s", cooldown_s))
	if particle_count < 1:
		problems.append("particle_count muss mindestens 1 sein (ist %d)." % particle_count)
	return problems

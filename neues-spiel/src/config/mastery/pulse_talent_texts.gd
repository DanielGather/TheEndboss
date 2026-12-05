class_name PulseTalentTexts
extends Resource
## Die Stärke der Pulsschlag-Talente als Text (Talente-Screen, PRD Talentbäume der Zauber 6), ein
## Teil der `UpgradeStrengthTexts` (eigene Resource, damit jener Katalog nicht über seine Grenze
## wächst). Die Zahlen kommen aus dem Effekt (`AbilityUpgradeEffect.describe_strength`); die
## Vorlagen haben benannte Platzhalter, `validate()` prüft sie.

@export_group("Ränge 1 bis 3")
## Schubwelle. Platzhalter: {distance}.
@export var push_format: String = "Stößt Getroffene {distance} px weg"
## Kernhitze. Platzhalter: {percent}.
@export var core_heat_format: String = "Zustand aus der inneren Hälfte +{percent} %"
## Taktgefühl. Platzhalter: {count}, {percent}.
@export var beat_format: String = "Jeder {count}. Puls: +{percent} % Radius"
## Brandung. Platzhalter: {percent}, {seconds}.
@export var surf_format: String = "Aufprall: {percent} % für beide Gegner, je alle {seconds} s"
## Randglut. Platzhalter: {percent}.
@export var edge_glow_format: String = "Rand: {percent} % des Schadens der Mitte"
## Dornenschlag. Platzhalter: {percent}, {seconds}.
@export
var thorn_pulse_format: String = "Getroffen: Puls mit {percent} %, höchstens alle {seconds} s"

## Die Texte der Ränge 4 bis 8 und der Meisterkarten (eigene Resource wegen der Grenze von 20
## öffentlichen Funktionen je Klasse).
@export var forms: PulseFormTexts = PulseFormTexts.new()


func describe_push(distance_px: float) -> String:
	return push_format.format({"distance": _number(distance_px)})


func describe_core_heat(percent: float) -> String:
	return core_heat_format.format({"percent": _number(percent)})


func describe_beat(every: int, radius_percent: float) -> String:
	return beat_format.format({"count": every, "percent": _number(radius_percent)})


func describe_surf(percent: float, cooldown_ms: float) -> String:
	return surf_format.format(
		{"percent": _number(percent), "seconds": _number(cooldown_ms / 1000.0)}
	)


func describe_edge_glow(percent: float) -> String:
	return edge_glow_format.format({"percent": _number(percent)})


func describe_thorn_pulse(percent: float, cooldown_ms: float) -> String:
	return thorn_pulse_format.format(
		{"percent": _number(percent), "seconds": _number(cooldown_ms / 1000.0)}
	)


## Prüft sich selbst (Regel 8): jeder Platzhalter da, kein Text leer. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var required_placeholders: Dictionary[String, PackedStringArray] = {
		"push_format": PackedStringArray(["distance"]),
		"core_heat_format": PackedStringArray(["percent"]),
		"beat_format": PackedStringArray(["count", "percent"]),
		"surf_format": PackedStringArray(["percent", "seconds"]),
		"edge_glow_format": PackedStringArray(["percent"]),
		"thorn_pulse_format": PackedStringArray(["percent", "seconds"]),
	}
	for property_name in required_placeholders:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), required_placeholders[property_name]
			)
		)
	for form_problem in forms.validate():
		problems.append("forms: %s" % form_problem)
	return problems


static func _number(value: float) -> String:
	return UpgradeStrengthTexts.format_number(value)

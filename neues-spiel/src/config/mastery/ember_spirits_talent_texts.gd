class_name EmberSpiritsTalentTexts
extends Resource
## Die Stärke der Glutgeister-Talente als Text (Talente-Screen, PRD Talentbäume der Zauber 7.3), ein
## Teil der `UpgradeStrengthTexts` (eigene Resource, damit jener Katalog nicht über seine Grenze
## wächst). Die Zahlen kommen aus dem Effekt (`AbilityUpgradeEffect.describe_strength`); die
## Vorlagen haben benannte Platzhalter, `validate()` prüft sie.

@export_group("Ränge 1 bis 3")
## Langlebig. Platzhalter: {percent}.
@export var lifetime_format: String = "Geister leben {percent} % länger"
## Jagdfieber. Platzhalter: {percent}.
@export var hunt_format: String = "Kill eines Stoßes: nächster Takt {percent} % früher"
## Brandopfer. Platzhalter: {seconds}, {percent}.
@export
var offering_format: String = "Jeder Stoß: −{seconds} s Leben des Geists, +{percent} % Schaden"
## Schutzgeist. Platzhalter: {radius}, {distance}.
@export var guard_format: String = "Gegner bis {radius} px um dich: {distance} px weggestoßen"
## Weiterjagen. Platzhalter: {percent}, {radius}.
@export var chase_format: String = "Kill: noch ein Stoß mit {percent} % im Umkreis {radius}"
## Trauerglut. Platzhalter: {percent}, {seconds}, {count}.
@export
var mourning_format: String = "Erlischt ein Geist: +{percent} % für {seconds} s, bis {count}-fach"
## Geisterwacht. Platzhalter: {percent}, {max}.
@export var ward_format: String = "Je Geist {percent} % weniger Schaden, bis {max} %"

@export_group("Ab Rang 4")
## Die Texte der Formen, der Ränge 6 und 8 und der Meisterkarten.
@export var forms: EmberSpiritsFormTexts = EmberSpiritsFormTexts.new()


func describe_lifetime(percent: float) -> String:
	return lifetime_format.format({"percent": _number(percent)})


func describe_hunt(percent: float) -> String:
	return hunt_format.format({"percent": _number(percent)})


func describe_offering(cost_ms: float, percent: float) -> String:
	return offering_format.format(
		{"seconds": _number(cost_ms / 1000.0), "percent": _number(percent)}
	)


func describe_guard(radius_px: float, push_px: float) -> String:
	return guard_format.format({"radius": _number(radius_px), "distance": _number(push_px)})


func describe_chase(radius_px: float, percent: float) -> String:
	return chase_format.format({"percent": _number(percent), "radius": _number(radius_px)})


func describe_mourning(percent: float, duration_ms: float, max_stacks: int) -> String:
	return (
		mourning_format
		. format(
			{
				"percent": _number(percent),
				"seconds": _number(duration_ms / 1000.0),
				"count": max_stacks,
			}
		)
	)


func describe_ward(percent: float, max_percent: float) -> String:
	return ward_format.format({"percent": _number(percent), "max": _number(max_percent)})


## Prüft sich selbst (Regel 8): jeder Platzhalter da, kein Text leer. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var required_placeholders: Dictionary[String, PackedStringArray] = {
		"lifetime_format": PackedStringArray(["percent"]),
		"hunt_format": PackedStringArray(["percent"]),
		"offering_format": PackedStringArray(["seconds", "percent"]),
		"guard_format": PackedStringArray(["radius", "distance"]),
		"chase_format": PackedStringArray(["percent", "radius"]),
		"mourning_format": PackedStringArray(["percent", "seconds", "count"]),
		"ward_format": PackedStringArray(["percent", "max"]),
	}
	for property_name in required_placeholders:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), required_placeholders[property_name]
			)
		)
	if forms == null:
		problems.append("forms fehlt.")
		return problems
	for form_problem in forms.validate():
		problems.append("forms: %s" % form_problem)
	return problems


static func _number(value: float) -> String:
	return UpgradeStrengthTexts.format_number(value)

class_name WorldBlazeConfig
extends Resource
## Die Fähigkeit „Weltenbrand“, die Verschmelzung von Feuersturm und Meteorschauer (PRD
## Fähigkeiten-Wandlung 5.2): Der Feuersturm bleibt, wie er ist; die Meteore fallen nur noch im
## Sturmgebiet (Ring zwischen `inner_radius_ratio` mal Wirbel-Radius und der Puls-Reichweite), öfter
## und stärker. Der Sog des Pulses zieht die Gegner in die Einschläge. **Schaden (Regel 9):** Sturm
## und Meteore sind die Werte ihrer Vorgänger (Feuersturm, Meteorschauer auf Stufe 5) mit den
## Charakterwerten und allgemeinen Karten; hier stehen nur Anteile.

@export_group("Vorgänger")
## ID der Option des Meteorschauers, dessen Stufe 5 die Meteore vorgibt.
@export var meteor_option_id: String = "unlock_meteor_shower"

@export_group("Meteore")
## Innenrand des Sturmgebiets als Anteil des Wirbel-Radius (0 bis 1). Beispiel: 0,5.
@export_range(0.0, 1.0, 0.05) var inner_radius_ratio: float = 0.5
## Schaden eines Meteors als Anteil des Meteorschauers auf Stufe 5 (größer als 0). Beispiel: 1,3.
@export var meteor_damage_ratio: float = 1.3
## Faktor auf die Zeit zwischen zwei Schauern (größer als 0). Beispiel: 0,7 = öfter.
@export var interval_multiplier: float = 0.7

@export_group("Upgrades")
## Tags (Aura, Fläche, Feuer) und Lebensraub-Koeffizient der Meteore.
@export var traits: AbilityTraits = AbilityTraits.new()

@export_group("Optik")
## Akzentfarbe des Weltenbrands (Regel 14): Weißglut. Färbt die Warnkreise seiner Meteore.
@export var accent_color: Color = Color("ffe9a8")


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for property_name: String in ["meteor_damage_ratio", "interval_multiplier"]:
		problems.append_array(
			ConfigChecks.find_positive_problems(property_name, get(property_name))
		)
	problems.append_array(
		ConfigChecks.find_range_problems("inner_radius_ratio", inner_radius_ratio, 0.0, 1.0)
	)
	if meteor_option_id.is_empty():
		problems.append("meteor_option_id fehlt.")
	if traits == null:
		problems.append("traits fehlt.")
	else:
		for traits_problem in traits.validate():
			problems.append("traits: %s" % traits_problem)
	return problems

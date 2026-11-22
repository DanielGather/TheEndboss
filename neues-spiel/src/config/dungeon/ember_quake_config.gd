class_name EmberQuakeConfig
extends Resource
## Die Fähigkeit „Glutbeben“, die Verschmelzung von Meteorschauer und Feuerwelle auf Stufe 5 (PRD
## Fähigkeiten-Wandlung 5.1): Die Meteore fallen wie auf Stufe 5, und jeder Einschlag schickt eine
## Feuerwelle vom Einschlagspunkt aus. Die Feuerwelle um die Figur entfällt. **Schaden (Regel 9):**
## Meteor und Welle sind Anteile der Vorgänger auf Stufe 5 (`meteor_option_id`,
## `wave_option_id`), mit den Charakterwerten und allgemeinen Karten gerechnet, nie feste Zahlen.

@export_group("Vorgänger")
## ID der Option des Meteorschauers, dessen Stufe 5 die Meteore vorgibt.
@export var meteor_option_id: String = "unlock_meteor_shower"
## ID der Option der Feuerwelle, deren Stufe 5 die Einschlagswellen als Maß nehmen.
@export var wave_option_id: String = "fire_wave"

@export_group("Meteore")
## Schaden eines Meteors als Anteil des Meteorschauers auf Stufe 5 (größer als 0). Beispiel: 1.
@export var meteor_damage_ratio: float = 1.0

@export_group("Einschlagswelle")
## Radius der Welle als Anteil des Radius der Feuerwelle auf Stufe 5 (größer als 0). Beispiel: 0,6.
@export var ring_radius_ratio: float = 0.6
## Schaden der Welle als Anteil der Feuerwelle auf Stufe 5 (größer als 0). Beispiel: 0,8.
@export var ring_damage_ratio: float = 0.8
## Wie stark die Welle Lebensraub auslöst, von 0 bis 1. Beispiel: 0,3.
@export_range(0.0, 1.0, 0.05) var ring_lifesteal_coefficient: float = 0.3

@export_group("Upgrades")
## Tags (Fläche, Feuer) und Lebensraub-Koeffizient der Meteore.
@export var traits: AbilityTraits = AbilityTraits.new()

@export_group("Optik")
## Akzentfarbe des Glutbebens (Regel 14): Magmarot. Färbt die Einschlagswellen.
@export var accent_color: Color = Color("e0442a")


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for property_name: String in ["meteor_damage_ratio", "ring_radius_ratio", "ring_damage_ratio"]:
		problems.append_array(
			ConfigChecks.find_positive_problems(property_name, get(property_name))
		)
	if meteor_option_id.is_empty():
		problems.append("meteor_option_id fehlt.")
	if wave_option_id.is_empty():
		problems.append("wave_option_id fehlt.")
	if traits == null:
		problems.append("traits fehlt.")
	else:
		for traits_problem in traits.validate():
			problems.append("traits: %s" % traits_problem)
	return problems

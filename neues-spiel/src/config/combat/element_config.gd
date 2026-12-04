class_name ElementConfig
extends Resource
## Die Elemente des Kampfes (PRD Elemente und Zustände 4.2): Feuer, Frost und Blitz, je genau
## einmal. Welches Element ein Treffer hat, bestimmt seine Quelle (`AbilityHit.element`); hier
## stehen nur Name, Beschreibung und Farbe.

@export_group("Elemente")
## Feuer, Frost und Blitz, je genau einmal.
@export var elements: Array[ElementDef] = []

@export_group("Regeln-Fenster")
## Die Texte der Seite „Elemente und Zustände“ und der Zeilen zu Schwäche und Resistenz
## (`ElementInfoBuilder`).
@export var info: ElementInfoConfig = null

@export_group("Höhepunkte und Leistung")
## Höchstens so viele Höhepunkte je Element gleichzeitig (Flammenzunge, Zerspringen,
## Blitzeinschlag); weitere fallen weg. Mindestens 1. Beispiel: 6.
@export var max_highlights_per_element: int = 6
## Höchstens so viele Lichter der Höhepunkte gleichzeitig, alle Elemente zusammen (mindestens 0).
## Beispiel: 2.
@export var max_highlight_lights: int = 2
## Ab mehr als so vielen Gegnern im Bild haben neue Höhepunkte keine Partikel (Form und Licht
## bleiben), mindestens 0. Beispiel: 100.
@export var particle_enemy_limit: int = 100
## Ab so vielen Geschossen des Feuerballs in der Luft bekommen neue Geschosse keine Funkenspur und
## keine Element-Verzierung (Kern und Glühen bleiben), damit viele Geschosse flüssig laufen (PRD
## Barriere/Schwarzglut/Verderben 6.3: die Zahl hat keine Grenze mehr). Mindestens 0. Beispiel: 24.
@export var projectile_trail_limit: int = 24
## „Blitzen verringern“ (Einstellungen): Lichtblitze und Lichter haben nur diesen Anteil ihrer
## Helligkeit, 0 bis 1. Beispiel: 0,25.
@export var reduced_flash_factor: float = 0.25
## „Blitzen verringern“: Das Glühen der Geschosse flackert höchstens so oft je Sekunde, die
## Entladungen um den Blitz-Kern springen höchstens so oft neu (größer als 0). Beispiel: 3 (Grenze
## für Lichtblitze, WCAG 2.3.1).
@export var reduced_flicker_max_per_s: float = 3.0


## Das Element dieser Art, oder `null`, wenn es fehlt (immer bei NONE).
func get_element(kind: Element.Kind) -> ElementDef:
	for element_def in elements:
		if element_def != null and element_def.element == kind:
			return element_def
	return null


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var counts: Dictionary[Element.Kind, int] = {}
	for index in elements.size():
		var element_def := elements[index]
		if element_def == null:
			problems.append("elements[%d] fehlt." % index)
			continue
		for element_problem in element_def.validate():
			problems.append("elements[%d]: %s" % [index, element_problem])
		counts[element_def.element] = counts.get(element_def.element, 0) + 1
	for kind: Element.Kind in [Element.Kind.FIRE, Element.Kind.FROST, Element.Kind.LIGHTNING]:
		if counts.get(kind, 0) != 1:
			problems.append(
				(
					"%s steht %d-mal in elements (soll einmal)."
					% [Element.Kind.keys()[kind], counts.get(kind, 0)]
				)
			)
	if info == null:
		problems.append("info fehlt.")
	else:
		for info_problem in info.validate():
			problems.append("info: %s" % info_problem)
	if max_highlights_per_element < 1:
		problems.append(
			(
				"max_highlights_per_element muss mindestens 1 sein (ist %d)."
				% max_highlights_per_element
			)
		)
	for count_name: String in [
		"max_highlight_lights", "particle_enemy_limit", "projectile_trail_limit"
	]:
		var count: int = get(count_name)
		if count < 0:
			problems.append("%s darf nicht negativ sein (ist %d)." % [count_name, count])
	problems.append_array(
		ConfigChecks.find_range_problems("reduced_flash_factor", reduced_flash_factor, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("reduced_flicker_max_per_s", reduced_flicker_max_per_s)
	)
	return problems

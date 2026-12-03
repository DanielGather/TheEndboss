class_name ElementConfig
extends Resource
## Die Elemente des Kampfes (PRD Elemente und Zustände 4.2): Feuer, Frost und Blitz, je genau
## einmal. Welches Element ein Treffer hat, bestimmt seine Quelle (`AbilityHit.element`); hier
## stehen nur Name, Beschreibung und Farbe.

@export_group("Elemente")
## Feuer, Frost und Blitz, je genau einmal.
@export var elements: Array[ElementDef] = []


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
	return problems

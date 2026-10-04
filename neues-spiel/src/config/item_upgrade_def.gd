class_name ItemUpgradeDef
extends Resource
## Alle Schritte, mit denen sich ein Ausrüstungs-Item verbessern lässt (ItemUpgradeDef in
## itemUpgrades.config.ts). Die Liste legt alles fest:
## - wie oft man das Item verbessern kann = Anzahl der Schritte
## - was jeder Schritt kostet und wie stark er ist = `ItemUpgradeStepDef`
## Eine leere Liste heißt: das Item lässt sich nicht verbessern.

@export_group("Item")
## ID des Ausrüstungs-Items (siehe `ItemDef.id`). Pflicht.
@export var item_id: String = ""

@export_group("Schritte")
## Reihenfolge = Reihenfolge der Stufen: Schritt 1 hebt das Item von Stufe 0 auf 1. Leer = nicht
## verbesserbar.
@export var steps: Array[ItemUpgradeStepDef] = []


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob das Item existiert und eine Ausrüstung ist,
## prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if item_id.is_empty():
		problems.append("item_id fehlt.")

	for step_index in steps.size():
		if steps[step_index] == null:
			problems.append("Schritt %d fehlt." % (step_index + 1))
			continue
		for step_problem in steps[step_index].validate():
			problems.append("Schritt %d: %s" % [step_index + 1, step_problem])
	return problems

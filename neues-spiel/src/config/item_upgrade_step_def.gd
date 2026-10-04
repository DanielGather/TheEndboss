class_name ItemUpgradeStepDef
extends Resource
## Ein Schritt beim Verbessern einer Ausrüstung: was er kostet und wie stark er ist
## (ItemUpgradeStepDef in itemUpgrades.config.ts). Steht als Sub-Resource in einem `ItemUpgradeDef`.

@export_group("Stärke")
## Zuwachs DIESES Schritts in Prozent auf alle Werte des Items (5 = +5 %). Muss größer als 0 sein.
## Wird mit den Schritten davor addiert: [5, 10, 15] gibt auf Stufe 1 +5 %, auf Stufe 2 +15 % und
## auf Stufe 3 +30 %. Der Bonus wirkt auf jeden Wert des Items einzeln (Leben, Schaden, Tempo, ...),
## fließt über die Charakterwerte also automatisch in alle Fähigkeiten ein.
@export var bonus_percent: float = 0.0

@export_group("Kosten")
## Ressourcen aus dem Inventar, die dieser Schritt kostet. Mindestens eine.
@export var cost: Array[RecipeInput] = []


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Kosten-Items existieren, prüft
## `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(bonus_percent) or bonus_percent <= 0.0:
		problems.append("bonus_percent muss eine Zahl größer als 0 sein (ist %s)." % bonus_percent)

	if cost.is_empty():
		problems.append("cost fehlt: jeder Schritt kostet mindestens eine Ressource.")
	for cost_index in cost.size():
		if cost[cost_index] == null:
			problems.append("cost[%d] fehlt." % cost_index)
			continue
		for cost_problem in cost[cost_index].validate():
			problems.append("cost[%d]: %s" % [cost_index, cost_problem])
	return problems

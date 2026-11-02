class_name LifestealHeal
extends RefCounted
## Das Ergebnis von `LifestealCalc.heal_for_hit`: die Heilung und das Budget danach. Nach `create`
## nie verändert.

## Wie viel der Treffer heilt.
var heal: float
## Was vom Heilbudget danach übrig ist.
var budget_left: float


static func create(healed: float, remaining_budget: float) -> LifestealHeal:
	var result := LifestealHeal.new()
	result.heal = healed
	result.budget_left = remaining_budget
	return result

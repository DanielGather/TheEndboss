class_name RelicEffect
extends Resource
## Was ein Relikt bewirkt (PRD_Sockel_Praegen 4.3), die Grundklasse: Der Wert kommt aus einem
## gewürfelten Wert des Relikts (`roll_index`) oder ist fest (`roll_index` -1, dann `value`).
## Die Arten: `RelicModifierEffect` (ändert `RunModifiers`) und `RelicBehaviorEffect` (Verhalten im
## Lauf, erst im Katalog-PRD benutzt).

## Welcher gewürfelte Wert benutzt wird (Reihenfolge wie `RelicDef.rolls`; -1 = fester Wert).
@export var roll_index: int = 0
## Der feste Wert (nur mit `roll_index` -1).
@export var value: float = 0.0
## Wird zum Wert addiert (z. B. -1, wenn der Wurf als Faktor „×1,7“ angezeigt wird, das Feld aber
## den Bonus +0,7 bekommt).
@export var value_offset: float = 0.0


## Der Wert dieses Effekts für diese Würfe.
func resolve_value(rolls_t: PackedFloat32Array, relic: RelicDef) -> float:
	if roll_index < 0 or roll_index >= relic.rolls.size():
		return value + value_offset
	var t := rolls_t[roll_index] if roll_index < rolls_t.size() else 0.0
	return relic.rolls[roll_index].value_for(t) + value_offset


## Prüft sich selbst gegen sein Relikt (Regel 8).
func validate_for(relic: RelicDef) -> Array[String]:
	var problems: Array[String] = []
	if roll_index >= relic.rolls.size():
		problems.append(
			"roll_index %d gibt es nicht (%d Würfe)." % [roll_index, relic.rolls.size()]
		)
	return problems

class_name RuneLevel
extends RefCounted
## Die Stufe, auf der eine Unterstützungs-Rune im Stab wirkt, und wie sie zustande kommt (PRD
## Barriere/Schwarzglut/Verderben 6.3): die Stufe des Items plus alle Zuschläge, die frei stapeln,
## höchstens `RuneConfig.max_effective_level` und mindestens 1. Darüber hat die Config keine Werte;
## die Rune wirkt dann auf der höchsten Stufe („Stufe 7, wirkt als Stufe 6“). Nach `create` nie
## verändert.

## Die Stufe der Rune selbst (als Item).
var item_level: int
## Die Zuschläge in fester Reihenfolge.
var bonuses: Array[RuneLevelBonus] = []
## Stufe des Items plus alle Zuschläge, ohne Deckel.
var uncapped_level: int
## Die Stufe, auf der sie wirkt.
var effective_level: int
## Die Stufe für die Spielerstärke: nur mit den Zuschlägen der Stabeigenschaft (die Zuschläge
## verderbter Runen zählen vorerst nicht zur Stärke, PRD Barriere/Schwarzglut/Verderben).
var power_level: int


static func create(
	rune_item_level: int, level_bonuses: Array[RuneLevelBonus], max_effective_level: int
) -> RuneLevel:
	var rune_level := RuneLevel.new()
	rune_level.item_level = rune_item_level
	rune_level.bonuses = level_bonuses
	rune_level.uncapped_level = rune_item_level
	var power_level := rune_item_level
	for bonus in level_bonuses:
		rune_level.uncapped_level += bonus.amount
		if bonus.source == RuneLevelBonus.Source.STAFF_TRAIT:
			power_level += bonus.amount
	rune_level.effective_level = clampi(rune_level.uncapped_level, 1, max_effective_level)
	rune_level.power_level = clampi(power_level, 1, max_effective_level)
	return rune_level


## Zählen die Zuschläge über die höchste Stufe hinaus, für die die Config Werte hat?
func is_capped() -> bool:
	return uncapped_level > effective_level

class_name RuneLevelBonus
extends RefCounted
## Ein Zuschlag auf die wirkende Stufe einer Unterstützungs-Rune (`RuneLevel`, PRD
## Barriere/Schwarzglut/Verderben 6.3): woher er kommt und um wie viele Stufen er sie hebt. Nach
## `create` nie verändert.

## Woher ein Zuschlag kommt.
enum Source {
	## Die Stabeigenschaft Lehrmeister.
	STAFF_TRAIT,
}

## Woher der Zuschlag kommt.
var source: Source
## Um so viele Stufen hebt er die Rune (über 0).
var amount: int


static func create(bonus_source: Source, levels: int) -> RuneLevelBonus:
	var bonus := RuneLevelBonus.new()
	bonus.source = bonus_source
	bonus.amount = levels
	return bonus

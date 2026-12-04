class_name RuneLevelBonus
extends RefCounted
## Ein Zuschlag auf die wirkende Stufe einer Unterstützungs-Rune (`RuneLevel`, PRD
## Barriere/Schwarzglut/Verderben 6.3): woher er kommt, wie er heißt und um wie viele Stufen er sie
## hebt (negativ: senkt, Einzelgängerin mit anderen Runen). Nach `create` nie verändert.

## Woher ein Zuschlag kommt.
enum Source {
	## Die Stabeigenschaft Lehrmeister.
	STAFF_TRAIT,
	## Der Zusatzbonus der Rune selbst (Aderlass, Einzelgängerin).
	CORRUPTION,
	## Eine Leitrune im Platz links daneben.
	GUIDE_RUNE,
}

## Woher der Zuschlag kommt.
var source: Source
## Um so viele Stufen hebt er die Rune (negativ: senkt sie).
var amount: int
## Name der Quelle für die Herleitung im Runen-Fenster (Eigenschaft oder Bonus); leer = keiner.
var source_name: String = ""


static func create(bonus_source: Source, levels: int, name: String = "") -> RuneLevelBonus:
	var bonus := RuneLevelBonus.new()
	bonus.source = bonus_source
	bonus.amount = levels
	bonus.source_name = name
	return bonus

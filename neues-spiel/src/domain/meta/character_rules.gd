class_name CharacterRules
extends RefCounted
## Die Regeln der Figur außerhalb von Fähigkeiten (PRD Berufungen und Passivbaum 5.3), gesammelt aus
## den vergebenen Knoten (`PassiveNodeBonus.rules`). `GameState` baut das Objekt, Dungeon und
## Boss-Kampf bekommen es zu Laufbeginn (Regel 5: als Wert, nicht über den Autoload). Leere Regeln
## ändern nichts. Nach `create` nie verändert.

var _rules: Array[PassiveRuleDef] = []


## Regeln in dieser Reihenfolge (die Liste wird kopiert).
static func create(rules: Array[PassiveRuleDef]) -> CharacterRules:
	var character_rules := CharacterRules.new()
	character_rules._rules = rules.duplicate()
	return character_rules


## Keine Regel (z. B. ohne Spiel oder ohne vergebene Regel-Knoten).
static func create_empty() -> CharacterRules:
	return CharacterRules.new()


## Gibt es gar keine Regel?
func is_empty() -> bool:
	return _rules.is_empty()


## Alle Regeln in der Reihenfolge der vergebenen Knoten (eine Kopie).
func get_rules() -> Array[PassiveRuleDef]:
	return _rules.duplicate()

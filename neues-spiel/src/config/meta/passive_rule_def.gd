class_name PassiveRuleDef
extends Resource
## Eine Regel der Figur außerhalb von Fähigkeiten (PRD Berufungen und Passivbaum 5.3), z. B.
## „erlittener Schaden verteilt sich über Zeit“: Ein Knoten gibt sie über `PassiveNodeBonus.rules`.
## Basisklasse ohne eigene Wirkung; jede Regel ist eine Unterklasse mit eigenen Werten. Dungeon und
## Boss-Kampf bekommen die Regeln der vergebenen Knoten zu Laufbeginn als `CharacterRules`.


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Unterklassen prüfen hier ihre Werte.
func validate() -> Array[String]:
	return []

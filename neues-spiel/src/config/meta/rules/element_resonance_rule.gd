class_name ElementResonanceRule
extends PassiveRuleDef
## Schlüsselknoten Gleichklang (PRD Berufungen und Passivbaum 5.2): Ein Treffer mit einem Element
## (Feuer, Frost, Blitz) zeichnet das Ziel eine Zeit lang. Solange nimmt es von Treffern der beiden
## anderen Elemente mehr Schaden, von Treffern desselben Elements weniger. Jeder Treffer mit
## Element zeichnet neu (das letzte Element zählt). Treffer ohne Element und Takte (Brand, Pfützen,
## Felder) zeichnen nicht und werden nicht verändert. Im Dungeon und im Boss-Kampf.

@export_group("Zeichen")
## So viele Millisekunden hält das Zeichen nach dem letzten Treffer mit Element. Beispiel: 4000.
@export var duration_ms: float = 4000.0

@export_group("Wirkung")
## So viel Prozent mehr Schaden nehmen gezeichnete Ziele von den beiden anderen Elementen.
## Beispiel: 20.
@export var other_element_damage_percent: float = 20.0
## So viel Prozent weniger Schaden nehmen gezeichnete Ziele vom eigenen Element. Beispiel: 10.
@export var same_element_resistance_percent: float = 10.0


## Faktor auf einen Treffer mit `element` an einem Ziel, das mit `mark` gezeichnet ist.
func get_factor(mark: Element.Kind, element: Element.Kind) -> float:
	if mark == element:
		return 1.0 - same_element_resistance_percent / 100.0
	return 1.0 + other_element_damage_percent / 100.0


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("duration_ms", duration_ms)
	problems.append_array(
		ConfigChecks.find_non_negative_problems(
			"other_element_damage_percent", other_element_damage_percent
		)
	)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"same_element_resistance_percent", same_element_resistance_percent, 0.0, 100.0
		)
	)
	return problems

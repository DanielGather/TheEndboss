@abstract class_name RuneWordEffect
extends AbilityUpgradeEffect
## Basis der Zusatzregeln der Runenwörter (PRD Zauber, Auslöser, Runenwörter 6, Etappe 13): Je
## Stufe eines Worts steht eine Zusatzregel als Effekt in der Config (`RuneWordDef`); sie trägt
## sich in `AbilityEffectTally.rune_words` ein (`RuneWordShape`), gleich für Dungeon und
## Boss-Kampf. Sie gilt nur für den Hauptzauber und ändert keine der gemeinsamen Summen (Schaden,
## Abklingzeit), damit die gemessene Spielerstärke unverändert bleibt.

## Der Text der Stärke dieser Stufe; Platzhalter sind die Namen aus `_get_values`, z. B.
## "Jeder {every}. Wurf: doppelt so viele Geschosse".
@export var strength_format: String = ""


func describe_strength(_texts: UpgradeStrengthTexts) -> String:
	var values: Dictionary = {}
	var numbers := _get_values()
	for key: String in numbers:
		values[key] = UpgradeStrengthTexts.format_number(numbers[key])
	return strength_format.format(values)


## Zwei gleiche Wörter zählen nicht doppelt; Glaskern und Gefräßig verdoppeln keine Zusatzregel.
func stacks_with_copies() -> bool:
	return false


## Die Zahlen dieser Stufe für `strength_format` (Name -> Wert).
@abstract func _get_values() -> Dictionary[String, float]


## Meldung, wenn der Text der Stärke fehlt; sonst leer.
func _find_format_problems() -> Array[String]:
	var problems: Array[String] = []
	if strength_format.strip_edges().is_empty():
		problems.append("strength_format fehlt.")
	return problems

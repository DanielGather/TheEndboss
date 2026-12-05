class_name CompanionBoostEffect
extends AbilityUpgradeEffect
## Stärkere Begleiter (Seelenrufer, PRD Zauber, Auslöser, Runenwörter 4.8): schnellerer
## Angriffstakt, mehr Reichweite (Umkreis, in dem sie Gegner suchen) und schnellere Neubildung. Ein
## Knoten setzt meist ein Feld; mehrere addieren sich (`CompanionShape`). Wirkt nur mit Begleitern.

## So viel Prozent schneller greifen die Begleiter an (der Takt teilt sich durch 1 + Prozent / 100;
## ab 0). Beispiel: 10.
@export var attack_speed_percent: float = 0.0
## So viel Prozent mehr Reichweite (ab 0). Beispiel: 20.
@export var range_percent: float = 0.0
## So viele Millisekunden schneller bilden sich erloschene Geister neu (ab 0). Beispiel: 1000.
@export var reform_faster_ms: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var shape := tally.companion_shape
	shape.attack_speed_percent += attack_speed_percent
	shape.range_percent += range_percent
	shape.reform_faster_ms += reform_faster_ms


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_companion_boost(attack_speed_percent, range_percent, reform_faster_ms)


func validate() -> Array[String]:
	var problems: Array[String] = []
	for field_name: String in ["attack_speed_percent", "range_percent", "reform_faster_ms"]:
		problems.append_array(ConfigChecks.find_non_negative_problems(field_name, get(field_name)))
	if attack_speed_percent + range_percent + reform_faster_ms <= 0.0:
		problems.append("gibt nichts (alle Werte 0).")
	return problems


## Wirkt nur mit Begleitern (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.COMPANION

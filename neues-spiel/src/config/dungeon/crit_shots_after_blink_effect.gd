class_name CritShotsAfterBlinkEffect
extends AbilityUpgradeEffect
## Kritische Feuerbälle nach dem Blink (neu, Schlüsselknoten „Blinkfeuer“ des Passivbaums, Wunsch
## von Daniel vom 15.11.2026): Nach jedem Blink sind die nächsten `shots` Schüsse des Feuerballs
## kritisch, mit dem Krit-Schaden der Endwerte (Regel 9). Ein neuer Blink füllt die Zahl wieder auf,
## sie wächst nicht über `shots`. Stapel addieren sich.

@export_group("Blinkfeuer")
## So viele Schüsse nach einem Blink sind kritisch (mindestens 1). Beispiel: 2.
@export var shots: int = 0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_crit_shots_after_blink(shots)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_crit_shots_after_blink(shots)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if shots < 1:
		problems.append("shots muss mindestens 1 sein (ist %d)." % shots)
	return problems

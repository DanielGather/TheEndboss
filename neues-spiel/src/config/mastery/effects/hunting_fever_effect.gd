class_name HuntingFeverEffect
extends AbilityUpgradeEffect
## Glutgeister-Talent "Jagdfieber" (Rang 2, PRD Talentbäume der Zauber 7.3): Tötet ein Stoß sein
## Ziel, kommt der nächste Angriffstakt früher (einmal je Takt).

@export_group("Jagdfieber")
## Um so viel Prozent des Takts früher (größer als 0, höchstens 100). Beispiel: 25.
@export var speedup_percent: float = 25.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.hunt_speedup_percent = maxf(talents.hunt_speedup_percent, speedup_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.describe_hunt(speedup_percent)


func validate() -> Array[String]:
	return _find_percent_problems(speedup_percent)

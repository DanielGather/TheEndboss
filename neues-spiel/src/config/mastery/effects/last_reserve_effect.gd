class_name LastReserveEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Letzte Reserve" (Rang 8, PRD Talentbäume der Zauber 7.4): Unter einer Schwelle
## des Lebens ist jede neue Mine sofort scharf und macht mehr Schaden. Nur am Hauptzauber.

@export_group("Letzte Reserve")
## Unter so viel Prozent Leben (größer als 0, höchstens 100). Beispiel: 35.
@export var life_percent: float = 35.0
## So viel Prozent mehr Schaden (größer als 0). Beispiel: 25.
@export var damage_percent: float = 25.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.reserve_life_percent = maxf(talents.reserve_life_percent, life_percent)
	talents.reserve_damage_percent = maxf(talents.reserve_damage_percent, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.forms.describe_reserve(life_percent, damage_percent)


func validate() -> Array[String]:
	var problems := _find_percent_problems(life_percent)
	problems.append_array(ConfigChecks.find_positive_problems("damage_percent", damage_percent))
	return problems

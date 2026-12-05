class_name AftershockEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Nachbeben" (Rang 3, PRD Talentbäume der Zauber 7.4): Kurz nach der Explosion
## bebt der Boden in einem größeren Umkreis noch einmal (eigener Krit-Wurf beim Legen, voller
## Treffer).

@export_group("Nachbeben")
## So lange nach der Explosion bebt der Boden, in Millisekunden (ab 0). Beispiel: 500.
@export var delay_ms: float = 500.0
## So viel Mal so groß wie der Umkreis der Explosion (größer als 0). Beispiel: 1,5.
@export var radius_factor: float = 1.5
## Schaden in Prozent einer Explosion (größer als 0, höchstens 100). Beispiel: 40.
@export var damage_percent: float = 40.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.aftershock_delay_ms = delay_ms
	talents.aftershock_radius_factor = maxf(talents.aftershock_radius_factor, radius_factor)
	talents.aftershock_damage_percent = maxf(talents.aftershock_damage_percent, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.describe_aftershock(delay_ms, radius_factor, damage_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_non_negative_problems("delay_ms", delay_ms)
	problems.append_array(ConfigChecks.find_positive_problems("radius_factor", radius_factor))
	problems.append_array(_find_percent_problems(damage_percent))
	return problems

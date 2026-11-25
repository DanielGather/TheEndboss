class_name AfterglowEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Nachglut" (Talentbaum-Umbau, 25.11.2026):
## Erlischt eine Feuerpfütze, explodiert sie. Viele Pfützen auf einmal treffen denselben Gegner nur
## einmal je Sperre.

@export_group("Nachglut")
## Schaden der Explosion in Prozent des Treffers, der sie legte (größer als 0, höchstens 100).
@export var damage_percent: float = 60.0
## Je Gegner höchstens eine Explosion in so vielen Millisekunden (größer als 0).
@export var cooldown_ms: float = 300.0
## Wie stark sie Lebensraub auslöst, 0 bis 1.
@export var lifesteal_coefficient: float = 0.1


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.afterglow = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_afterglow(damage_percent)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_percent_problems(damage_percent))
	problems.append_array(ConfigChecks.find_positive_problems("cooldown_ms", cooldown_ms))
	problems.append_array(
		ConfigChecks.find_range_problems("lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0)
	)
	return problems

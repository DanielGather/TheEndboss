class_name ImpactEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Aufprall": Prallt ein weggestoßener Gegner (Rückstoß) gegen einen anderen,
## nehmen beide Schaden. Jeder Gegner höchstens einmal je `cooldown_ms`, der Aufprall selbst stößt
## nicht weiter: In einer Horde gibt es so keine Kettenreaktion.

@export_group("Aufprall")
## Schaden für beide in Prozent des stoßenden Treffers (größer als 0). Beispiel: 40.
@export var damage_percent: float = 40.0
## So lange nimmt ein Gegner danach keinen weiteren Aufprall, in Millisekunden (größer als 0).
@export var cooldown_ms: float = 1000.0
## Wie stark der Aufprall Lebensraub auslöst, als Anteil dessen, was der Treffer auslöst (0 bis 1).
@export var lifesteal_coefficient: float = 0.5


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.impact = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_impact(damage_percent, cooldown_ms)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_percent_problems(damage_percent))
	problems.append_array(ConfigChecks.find_positive_problems("cooldown_ms", cooldown_ms))
	problems.append_array(
		ConfigChecks.find_range_problems("lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0)
	)
	return problems

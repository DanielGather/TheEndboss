class_name LongShotEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Weitschuss" (Rang 2, PRD Feuerball-Talentbaum 5, neu): Je volle Stufe
## Flugstrecke (von der Stabspitze bis zum Treffer) macht der Feuerball mehr Schaden, höchstens bis
## zur Obergrenze. Gilt für den Treffer und seine Explosion.

@export_group("Weitschuss")
## Strecke je Stufe in Einheiten (größer als 0). Beispiel: 150 = alle 150 px eine Stufe.
@export var step_px: float = 150.0
## Zuschlag auf den Schaden je volle Stufe in Prozent (größer als 0, höchstens 100). Beispiel: 10.
@export var percent_per_step: float = 10.0
## Höchster Zuschlag in Prozent (größer als 0). Beispiel: 40 = höchstens +40 %.
@export var max_percent: float = 40.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.set_long_shot(step_px, percent_per_step, max_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_long_shot(step_px, percent_per_step, max_percent)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("step_px", step_px))
	problems.append_array(_find_percent_problems(percent_per_step))
	problems.append_array(ConfigChecks.find_positive_problems("max_percent", max_percent))
	return problems

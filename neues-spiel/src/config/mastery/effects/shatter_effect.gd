class_name ShatterEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Splitterglut" (Rang 4, PRD Feuerball-Talentbaum 5, neu): Beim ersten Treffer
## zerfällt der Feuerball in Splitter, die gleichmäßig im Kreis auseinanderfliegen (der erste in
## Flugrichtung). Jeder Splitter ist ein kleiner Feuerball mit einem Anteil des Treffers als
## Schaden; er endet an seinem ersten Treffer oder an seiner Reichweite.

@export_group("Splitterglut")
## Wie viele Splitter (mindestens 1). Beispiel: 5.
@export var count: int = 5
## Schaden je Splitter in Prozent des Treffers (größer als 0, höchstens 100). Beispiel: 35.
@export var damage_percent: float = 35.0
## Fluggeschwindigkeit der Splitter in Einheiten pro Sekunde (größer als 0). Beispiel: 600.
@export var speed_px: float = 600.0
## Wie weit ein Splitter fliegt, in Einheiten (größer als 0). Beispiel: 220.
@export var range_px: float = 220.0
## Größe des Bildes eines Splitters relativ zum Feuerball (größer als 0). Beispiel: 0,45. Der
## Trefferkreis bleibt der des Feuerballs.
@export var visual_scale: float = 0.45
## Wie stark der Schaden der Splitter Lebensraub auslöst, 0 bis 1. PRD-Startwert: 0,5.
@export var lifesteal_coefficient: float = 0.5


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.shatter = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_shatter(count, damage_percent)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if count < 1:
		problems.append("count muss mindestens 1 sein (ist %d)." % count)
	problems.append_array(_find_percent_problems(damage_percent))
	problems.append_array(ConfigChecks.find_positive_problems("speed_px", speed_px))
	problems.append_array(ConfigChecks.find_positive_problems("range_px", range_px))
	problems.append_array(ConfigChecks.find_positive_problems("visual_scale", visual_scale))
	problems.append_array(
		ConfigChecks.find_range_problems("lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0)
	)
	return problems

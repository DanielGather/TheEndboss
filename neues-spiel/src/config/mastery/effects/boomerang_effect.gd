class_name BoomerangEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Bumerang" (Rang 3, PRD Feuerball-Talentbaum 5, neu): Am Ende seiner Bahn
## (letzter Treffer, größte Reichweite oder Rand der Welt) erlischt der Feuerball nicht, sondern
## kehrt um und fliegt der Figur nach. Auf dem Rückweg trifft er mit weniger Schaden, jeden Gegner
## höchstens einmal je Flug, und erlischt bei der Figur.

@export_group("Bumerang")
## Schaden auf dem Rückweg in Prozent des Hinwegs (größer als 0, höchstens 100). Beispiel: 60.
@export var return_damage_percent: float = 60.0
## Wie nah der zurückkehrende Feuerball der Mitte der Figur kommen muss, um zu erlöschen, in
## Einheiten (größer als 0). Beispiel: 30.
@export var catch_radius_px: float = 30.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.set_boomerang(return_damage_percent, catch_radius_px)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_boomerang(return_damage_percent)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_percent_problems(return_damage_percent))
	problems.append_array(ConfigChecks.find_positive_problems("catch_radius_px", catch_radius_px))
	return problems

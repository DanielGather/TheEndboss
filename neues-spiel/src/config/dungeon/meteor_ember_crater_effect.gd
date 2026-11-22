class_name MeteorEmberCraterEffect
extends AbilityUpgradeEffect
## Wandlung des Meteorschauers „Glutkrater“ (PRD Fähigkeiten-Wandlung 4.1): Jeder Einschlag
## hinterlässt ein Lavafeld, das Gegner darin in Takten verbrennt (`EmberPuddleField`, dieselben
## Feuerpfützen wie Glutsamen). Preis: weniger Einschlagschaden. Der Takt ist ein Anteil des
## Meteor-Schadens vor dem Preis (Regel 9).

@export_group("Lavafeld")
## Radius des Lavafelds als Anteil des Meteor-Radius (größer als 0). Beispiel: 0,6.
@export var radius_factor: float = 0.6
## Dauer, Takt, Schaden je Takt (in Prozent des Meteor-Schadens), Lebensraub, Obergrenze und
## Aussehen des Lavafelds. Sein `radius_px` gilt nicht (der Radius kommt aus `radius_factor`).
@export var lava: FirePuddleParams

@export_group("Preis")
## Faktor auf den Schaden des Einschlags (größer als 0, höchstens 1). Beispiel: 0,7 = −30 %.
@export var impact_damage_multiplier: float = 0.7


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.meteor_ember_crater = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_ember_crater(impact_damage_multiplier)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("radius_factor", radius_factor))
	if lava == null:
		problems.append("lava fehlt.")
	else:
		for lava_problem in lava.validate():
			problems.append("lava: %s" % lava_problem)
	var multiplier := impact_damage_multiplier
	if not is_finite(multiplier) or multiplier <= 0.0 or multiplier > 1.0:
		problems.append(
			"impact_damage_multiplier muss größer als 0 und höchstens 1 sein (ist %s)." % multiplier
		)
	return problems

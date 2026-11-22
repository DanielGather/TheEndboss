class_name MeteorWorldbreakerEffect
extends AbilityUpgradeEffect
## Wandlung des Meteorschauers „Weltenbrecher“ (PRD Fähigkeiten-Wandlung 4.1): Alle Meteore eines
## Schauers verschmelzen zu einem Riesenmeteor. Sein Schaden ist die Summe der Meteore, die sonst
## gefallen wären (die Stufen des Meteorschauers zählen weiter), er zielt auf die dichteste
## Gegnergruppe und stößt die Getroffenen zurück. Preis: längere Abklingzeit und Vorwarnung. Alles
## sind Faktoren auf die effektiven Werte (Regel 9).

@export_group("Riesenmeteor")
## Schaden als Anteil der Summe aller Meteore eines Schauers (größer als 0). Beispiel: 1 = genau
## die Summe.
@export var damage_factor: float = 1.0
## Radius als Vielfaches des Meteor-Radius (größer als 0). Beispiel: 2 (216 → 432).
@export var radius_multiplier: float = 2.0
## Rückstoß der getroffenen Gegner vom Einschlag weg, in Einheiten (mindestens 0). Beispiel: 140.
@export var knockback_px: float = 140.0

@export_group("Preis")
## Faktor auf die Zeit zwischen zwei Schauern (mindestens 1). Beispiel: 1,3 = +30 %.
@export var interval_multiplier: float = 1.3
## Faktor auf die Vorwarnzeit (mindestens 1). Beispiel: 1,5.
@export var warning_multiplier: float = 1.5


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.meteor_worldbreaker = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_worldbreaker(interval_multiplier, warning_multiplier)


func validate() -> Array[String]:
	var problems: Array[String] = []
	for property_name: String in ["damage_factor", "radius_multiplier"]:
		problems.append_array(
			ConfigChecks.find_positive_problems(property_name, get(property_name))
		)
	problems.append_array(ConfigChecks.find_non_negative_problems("knockback_px", knockback_px))
	for property_name: String in ["interval_multiplier", "warning_multiplier"]:
		var factor: float = get(property_name)
		if not is_finite(factor) or factor < 1.0:
			problems.append("%s muss mindestens 1 sein (ist %s)." % [property_name, factor])
	return problems

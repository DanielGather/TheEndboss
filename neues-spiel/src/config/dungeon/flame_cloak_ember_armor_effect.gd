class_name FlameCloakEmberArmorEffect
extends AbilityUpgradeEffect
## Wandlung des Flammenmantels „Glutpanzer“ (PRD Fähigkeiten-Wandlung 4.3): Die Figur nimmt weniger
## Schaden von allem, und Nahkämpfer, die sie treffen, bekommen Rückschaden. Preis: kleinerer
## Radius. Der Rückschaden ist ein Anteil des Aura-Ticks (Regel 9).

@export_group("Glutpanzer")
## So viel Prozent weniger Schaden nimmt die Figur von allem (größer als 0, unter 100). Beispiel:
## 15.
@export var damage_taken_reduction_percent: float = 15.0
## Rückschaden an einem Nahkämpfer, der die Figur trifft, als Vielfaches des Aura-Ticks (größer als
## 0). Beispiel: 3.
@export var thorns_damage_ratio: float = 3.0
## Wie stark der Rückschaden Lebensraub auslöst, von 0 bis 1. Beispiel: 0 = gar nicht.
@export_range(0.0, 1.0, 0.05) var thorns_lifesteal_coefficient: float = 0.0

@export_group("Preis")
## Faktor auf den Radius der Aura (größer als 0, höchstens 1). Beispiel: 0,6.
@export var radius_multiplier: float = 0.6


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.cloak_ember_armor = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_radius_price(radius_multiplier)


func validate() -> Array[String]:
	var problems: Array[String] = []
	var reduction := damage_taken_reduction_percent
	if not is_finite(reduction) or reduction <= 0.0 or reduction >= 100.0:
		problems.append(
			"damage_taken_reduction_percent muss zwischen 0 und 100 liegen (ist %s)." % reduction
		)
	problems.append_array(
		ConfigChecks.find_positive_problems("thorns_damage_ratio", thorns_damage_ratio)
	)
	if not is_finite(radius_multiplier) or radius_multiplier <= 0.0 or radius_multiplier > 1.0:
		problems.append(
			"radius_multiplier muss größer als 0 und höchstens 1 sein (ist %s)." % radius_multiplier
		)
	return problems

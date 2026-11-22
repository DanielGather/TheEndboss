class_name FlameCloakCorpseIgniterEffect
extends AbilityUpgradeEffect
## Wandlung des Flammenmantels „Leichenzünder“ (PRD Fähigkeiten-Wandlung 4.3): Stirbt ein Gegner in
## der Aura (egal wodurch), explodiert er und trifft alle Gegner um sich; stirbt dabei einer in der
## Aura, explodiert auch er. Preis: weniger Aura-Schaden. Der Explosionsschaden ist ein Anteil des
## Aura-Ticks (Regel 9).

@export_group("Explosion")
## Radius einer Explosion in Einheiten (größer als 0). Beispiel: 90.
@export var explosion_radius_px: float = 90.0
## Schaden einer Explosion als Vielfaches des Aura-Ticks nach dem Preis (größer als 0). Beispiel: 4.
@export var explosion_damage_ratio: float = 4.0
## Höchstens so viele Explosionen je Sekunde (Leistung und Lesbarkeit; größer als 0). Beispiel: 12.
@export var max_explosions_per_second: float = 12.0
## Wie stark der Explosionsschaden Lebensraub auslöst, von 0 bis 1. Beispiel: 0 = gar nicht.
@export_range(0.0, 1.0, 0.05) var lifesteal_coefficient: float = 0.0

@export_group("Preis")
## Faktor auf den Schaden je Tick (größer als 0, höchstens 1). Beispiel: 0,75 = −25 %.
@export var damage_multiplier: float = 0.75


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.cloak_corpse_igniter = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_damage_price(damage_multiplier)


func validate() -> Array[String]:
	var problems: Array[String] = []
	for property_name: String in [
		"explosion_radius_px", "explosion_damage_ratio", "max_explosions_per_second"
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(property_name, get(property_name))
		)
	if not is_finite(damage_multiplier) or damage_multiplier <= 0.0 or damage_multiplier > 1.0:
		problems.append(
			"damage_multiplier muss größer als 0 und höchstens 1 sein (ist %s)." % damage_multiplier
		)
	return problems

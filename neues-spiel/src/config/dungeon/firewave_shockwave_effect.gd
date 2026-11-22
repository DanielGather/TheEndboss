class_name FirewaveShockwaveEffect
extends AbilityUpgradeEffect
## Wandlung der Feuerwelle „Druckwelle“ (PRD Fähigkeiten-Wandlung 4.2): Beide Pulse stoßen die
## getroffenen Gegner von der Mitte der Welle weg. Preis: weniger Schaden. Faktor auf die effektiven
## Werte (Regel 9).

@export_group("Druckwelle")
## Wie weit ein Puls die Getroffenen wegstößt, in Einheiten (größer als 0). Beispiel: 150.
@export var knockback_px: float = 150.0

@export_group("Preis")
## Faktor auf den Schaden je Puls (größer als 0, höchstens 1). Beispiel: 0,75 = −25 %.
@export var damage_multiplier: float = 0.75


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.firewave_shockwave = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_damage_price(damage_multiplier)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("knockback_px", knockback_px))
	if not is_finite(damage_multiplier) or damage_multiplier <= 0.0 or damage_multiplier > 1.0:
		problems.append(
			"damage_multiplier muss größer als 0 und höchstens 1 sein (ist %s)." % damage_multiplier
		)
	return problems

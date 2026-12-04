class_name ExplosionOnImpactEffect
extends AbilityUpgradeEffect
## Explosion beim Einschlag (`explosionOnImpact`, Schlüsselknoten „Glutbersten“ im Passivbaum; das
## Level-up-Upgrade „Explosionsradius“ gibt es seit dem 20.11.2026 nicht mehr): zusätzlicher
## Flächenschaden um den Einschlagspunkt (der direkt getroffene Gegner zählt nicht doppelt). Die
## Option gibt es nur einmal je Lauf; die Werte gibt der erste Stapel vor.

@export_group("Explosion")
## Radius um den Einschlagspunkt in Einheiten (größer als 0). Referenzwert (radiusPx): 80.
@export var radius_px: float = 0.0
## Schaden der Explosion relativ zum Schaden des auslösenden Treffers; 1 = gleicher Schaden.
## Referenzwert (damageMultiplier): 0.6.
@export var damage_multiplier: float = 1.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_explosion(radius_px, damage_multiplier)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_explosion(radius_px, damage_multiplier)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	problems.append_array(
		ConfigChecks.find_positive_problems("damage_multiplier", damage_multiplier)
	)
	return problems


## Wirkt nur mit Geschossen (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.PROJECTILE


## Mehrere zählen nicht doppelt (es gilt eine Explosion): Glaskern und Gefräßig verdoppeln weder
## Wirkung noch Preis.
func stacks_with_copies() -> bool:
	return false

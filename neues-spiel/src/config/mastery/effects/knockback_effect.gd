class_name KnockbackEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Rückstoß" (Rang 2, PRD Feuerball-Talentbaum 5, neu): Der direkt getroffene
## Gegner wird in Flugrichtung weggestoßen und bleibt dabei in der Welt. Ein Gegner, der gerade fest
## steht (Magier während seines Strahls), bleibt stehen.

@export_group("Rückstoß")
## Wie weit der getroffene Gegner weggestoßen wird, in Einheiten (größer als 0). Beispiel: 50.
@export var distance_px: float = 50.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.set_knockback(distance_px)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_knockback(distance_px)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("distance_px", distance_px)

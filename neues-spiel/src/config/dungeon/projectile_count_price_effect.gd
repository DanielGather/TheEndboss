class_name ProjectileCountPriceEffect
extends AbilityUpgradeEffect
## Preis der Karte Engführung (PRD Karten, Builds und Entwicklungen 5.4): weniger Geschosse je Wurf,
## nie unter eins (`AbilityStats.build_projectile_plans`); ebenso weniger Begleiter und weniger
## gleichzeitige Fallen (je nie unter eins).

@export_group("Preis")
## So viele Geschosse weniger je Wurf (1 bis 5).
@export var count: int = 1


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.projectile_count_reduction += count
	tally.companion_shape.extra_spirits -= count
	tally.trap_shape.extra_traps -= count


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_fewer_projectiles(count)


func is_price() -> bool:
	return true


func without_price() -> AbilityUpgradeEffect:
	var free := duplicate() as ProjectileCountPriceEffect
	free.count = 0
	return free


func validate() -> Array[String]:
	if count < 1 or count > 5:
		return ["count muss von 1 bis 5 liegen (ist %d)." % count] as Array[String]
	return [] as Array[String]

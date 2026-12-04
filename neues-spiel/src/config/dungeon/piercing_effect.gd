class_name PiercingEffect
extends AbilityUpgradeEffect
## Durchschlag (`piercing`, Upgrade "Durchschlag"): ein Projektil durchschlägt `additional_hits`
## Gegner mehr, bevor es vergeht. Die Schleife ist allgemein, jede Fähigkeit, die sie nutzt, bekommt
## den Durchschlag mit. Stapel addieren sich.

@export_group("Durchschlag")
## Zusätzliche Gegner, die ein Projektil durchschlagen darf (mindestens 1). Referenzwert
## (additionalHits): 1.
@export var additional_hits: int = 0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_piercing(additional_hits)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_piercing(additional_hits)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if additional_hits < 1:
		problems.append("additional_hits muss mindestens 1 sein (ist %d)." % additional_hits)
	return problems


## Wirkt nur mit Geschossen (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.PROJECTILE

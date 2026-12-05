class_name RuneCircleEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Runenzirkel" (Rang 5, Vertiefung des Glyphenkreises, PRD Talentbäume der
## Zauber 7.4): Der Glyphenkreis legt seinen Ring öfter (nur am Hauptzauber, wie der Ring selbst).

@export_group("Runenzirkel")
## Jedes so vielte Legen legt den Ring (mindestens 1). Beispiel: 3.
@export var every_nth: int = 3


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.ring_every_nth = (
		every_nth if talents.ring_every_nth <= 0 else mini(talents.ring_every_nth, every_nth)
	)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.forms.describe_rune_circle(every_nth)


func validate() -> Array[String]:
	if every_nth < 1:
		return ["every_nth muss mindestens 1 sein."] as Array[String]
	return [] as Array[String]

class_name ChainJumpRadiusEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Weitsprung" (Rang 1, PRD Talentbäume der Zauber 5): Der Blitz sucht sein
## nächstes Ziel in einem größeren Umkreis (`ChainShape.get_jump_radius`). Mehrere addieren sich.

@export_group("Weitsprung")
## Zuschlag auf den Sprung-Umkreis in Prozent (größer als 0, höchstens 100). Beispiel: 25.
@export var percent: float = 25.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.chain_talents.jump_radius_bonus_percent += percent


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_jump_radius(percent)


func validate() -> Array[String]:
	return _find_percent_problems(percent)

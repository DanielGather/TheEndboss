class_name DenseFieldEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Dichtes Feld" (Rang 6, PRD Talentbäume der Zauber 7.4): Mehr Minen liegen
## gleichzeitig. Nur am Hauptzauber.

@export_group("Dichtes Feld")
## So viele Minen mehr gleichzeitig (mindestens 1). Beispiel: 2 (6 → 8).
@export var extra_mines: int = 2


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.mine_talents.extra_mines += extra_mines


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.forms.describe_dense_field(extra_mines)


func validate() -> Array[String]:
	if extra_mines < 1:
		return ["extra_mines muss mindestens 1 sein."] as Array[String]
	return [] as Array[String]

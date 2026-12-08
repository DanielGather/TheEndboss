class_name MaxLifePriceEffect
extends AbilityUpgradeEffect
## Preis der Karte Gläserne Macht (PRD Karten, Builds und Entwicklungen 5.4): weniger maximales
## Leben im Lauf. Die Welt rechnet es in das maximale Leben ein (`get_max_life_factor`).

@export_group("Preis")
## So viel Prozent weniger maximales Leben (über 0, höchstens 50). Beispiel: 20.
@export var percent: float = 20.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.max_life_price_percent += percent


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_max_life_price(percent)


func is_price() -> bool:
	return true


func without_price() -> AbilityUpgradeEffect:
	var free := duplicate() as MaxLifePriceEffect
	free.percent = 0.0
	return free


func validate() -> Array[String]:
	if not is_finite(percent) or percent <= 0.0 or percent > 50.0:
		return ["percent muss über 0 und höchstens 50 sein (ist %s)." % percent] as Array[String]
	return [] as Array[String]

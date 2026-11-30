class_name DamagePriceEffect
extends AbilityUpgradeEffect
## Der Schadens-Preis einer Rune (PRD Stäbe/Runen/Passivbaum 5.2 und Etappe 9): Er nimmt seinen
## Anteil von dem Schaden, den Zuschläge und die Preise der anderen Runen übrig lassen. Mehrere
## Preise **multiplizieren** sich (0,5 mal 0,7), statt sich zu addieren, sonst nähmen drei Runen
## zusammen mehr als den ganzen Schaden. Der `StaffLoadout` erzeugt je Rune einen Effekt; er steht
## in keiner `.tres`.

## Abzug in Prozent (über 0, unter 100). Beispiel: 30 = es bleiben 70 % des Schadens.
var percent: float = 0.0


static func create(price_percent: float) -> DamagePriceEffect:
	var effect := DamagePriceEffect.new()
	effect.percent = price_percent
	return effect


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_damage_price(percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_damage_bonus(-percent)


func validate() -> Array[String]:
	if percent <= 0.0 or percent >= 100.0:
		return ["percent muss über 0 und unter 100 liegen (ist %s)." % percent]
	return []

class_name EndlessSparkEffect
extends AbilityUpgradeEffect
## Meisterkarte "Endlosfunke" (nach Wanderfunke und Meisterkarte, PRD Talentbäume der Zauber 5): Der
## Wanderfunke springt auch auf Gegner, die er in diesem Wurf schon getroffen hat (nie auf den, auf
## dem er gerade ist), wenn kein neuer in Reichweite ist. Stufe 2 verliert je Sprung weniger.

@export_group("Endlosfunke")
## So viel Prozent verliert jeder Sprung höchstens (größer als 0, höchstens 100); gilt, wenn
## kleiner als beim Wanderfunken. Beispiel: 7.
@export var loss_percent: float = 10.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.chain_talents
	talents.rejumps = true
	if talents.endless_loss_percent <= 0.0:
		talents.endless_loss_percent = loss_percent
		return
	talents.endless_loss_percent = minf(talents.endless_loss_percent, loss_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_endless_spark(loss_percent)


func validate() -> Array[String]:
	return _find_percent_problems(loss_percent)

class_name ExtraJumpsEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Verzweigung (PRD Kettenblitz/Pulsschlag 6, Etappe 7): Der Kettenblitz
## springt zu mehr Gegnern. Im Boss-Kampf schlägt er für jeden Sprung ohne neues Ziel erneut im
## selben Ziel ein. Stapel addieren sich. Der Preis (weniger Schaden je Treffer) steht in der Rune.

## Sprünge zusätzlich zu denen des Kettenblitzes (ab 1). Beispiel: 2.
@export var extra_jumps: int = 1


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_extra_jumps(extra_jumps)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_extra_jumps(extra_jumps)


func validate() -> Array[String]:
	if extra_jumps < 1:
		return ["extra_jumps muss mindestens 1 sein (ist %d)." % extra_jumps]
	return []


## Wirkt nur mit einer Kette (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.CHAIN

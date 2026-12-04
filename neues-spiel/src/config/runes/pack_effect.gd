class_name PackEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Rudel (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe 3): mehr Glutgeister.
## Der Preis (jeder Geist macht weniger Schaden) steht wie bei allen Runen als Schadens-Preis in der
## `SupportRuneDef`. Mehrere addieren sich; die Obergrenze steht in der `EmberSpiritsConfig`.

## So viele Geister mehr (ab 1). Beispiel: 1.
@export var extra_spirits: int = 1


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_pack(extra_spirits)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_pack(extra_spirits)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if extra_spirits < 1:
		problems.append("extra_spirits muss mindestens 1 sein (ist %d)." % extra_spirits)
	return problems


## Wirkt nur mit Begleitern (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.COMPANION

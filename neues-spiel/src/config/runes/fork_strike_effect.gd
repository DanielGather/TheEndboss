class_name ForkStrikeEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Gabelblitz (PRD Kettenblitz/Pulsschlag 6, Etappe 7): Der erste Einschlag
## des Kettenblitzes trifft zusätzlich Gegner neben dem Ziel (im Sprung-Umkreis, die nächsten
## zuerst) mit dem Schaden des ersten Treffers; jeder dieser Zweige springt für sich weiter. Keiner
## trifft einen Gegner, den derselbe Wurf schon getroffen hat. Im Boss-Kampf schlägt ein Zweig ohne
## Gegner daneben noch einmal im ersten Ziel ein. Stapel addieren sich. Der Preis (längere
## Abklingzeit) steht in der Rune.

## Gegner neben dem ersten Ziel, die der erste Einschlag zusätzlich trifft (ab 1). Beispiel: 1.
@export var fork_count: int = 1


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_fork_strikes(fork_count)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_fork_strike(fork_count)


func validate() -> Array[String]:
	if fork_count < 1:
		return ["fork_count muss mindestens 1 sein (ist %d)." % fork_count]
	return []


## Wirkt nur mit einer Kette (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.CHAIN

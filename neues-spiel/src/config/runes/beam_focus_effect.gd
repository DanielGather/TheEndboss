class_name BeamFocusEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Bündelung (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe 2): Der Strahl
## heizt schneller auf; dafür reicht er weniger weit (im Dungeon und im Boss-Kampf). Stapel
## addieren das Aufheizen, die Abzüge von der Reichweite multiplizieren sich.

## So viel Prozent schneller heizt der Strahl auf (über 0). Beispiel: 30.
@export var heat_speed_percent: float = 30.0
## Abzug von der Reichweite des Strahls in Prozent (0 bis unter 100). Beispiel: 20.
@export var range_price_percent: float = 20.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_beam_focus(heat_speed_percent, range_price_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_beam_focus(heat_speed_percent, range_price_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("heat_speed_percent", heat_speed_percent)
	if range_price_percent < 0.0 or range_price_percent >= 100.0:
		problems.append(
			"range_price_percent muss von 0 bis unter 100 liegen (ist %s)." % range_price_percent
		)
	return problems


## Wirkt nur mit einem Strahl (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.CHANNEL


## Ohne den Abzug von der Reichweite (Entfesselt).
func without_price() -> AbilityUpgradeEffect:
	var free := duplicate() as BeamFocusEffect
	free.range_price_percent = 0.0
	return free

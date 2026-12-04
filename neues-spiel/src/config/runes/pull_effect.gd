class_name PullEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Strudel (PRD Kettenblitz/Pulsschlag 6, Etappe 8): Jeder Puls zieht die
## getroffenen Gegner ein Stück zur Mitte, wo er am stärksten trifft (nie über die Mitte hinaus).
## Bosse und die Ziele der Arena stehen fest; im Boss-Kampf zählen sie für den Schaden stattdessen
## um so viel näher an der Mitte (`PulseArenaSpell`). Mehrere addieren sich.

## So weit zieht ein Puls jeden getroffenen Gegner zur Mitte, in Einheiten (über 0). Beispiel: 45.
@export var pull_px: float = 30.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_pull(pull_px)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_pull(pull_px)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("pull_px", pull_px)


## Wirkt nur mit einer Fläche (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.AREA

class_name CompanionReturnEffect
extends AbilityUpgradeEffect
## Kernregel Wiederkehr des Seelenrufers (PRD Zauber, Auslöser, Runenwörter 4.8): Erlischt ein
## Begleiter, explodiert er (am Gegner im Umkreis, der der Figur am nächsten ist, wie bei
## Opferglut) und kehrt sofort zurück (keine Neubildung). Mit Opferglut explodiert er zweimal.
## Mehrere zählen nicht doppelt (die stärkste Explosion).

## Schaden der Explosion in Prozent eines Stoßes (über 0). Beispiel: 200.
@export var explosion_percent: float = 200.0
## Umkreis der Explosion vor dem Flächen-Faktor (über 0). Beispiel: 100.
@export var radius_px: float = 100.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var shape := tally.companion_shape
	shape.return_percent = maxf(shape.return_percent, explosion_percent)
	shape.return_radius_px = maxf(shape.return_radius_px, radius_px)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_companion_return(explosion_percent, radius_px)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("explosion_percent", explosion_percent)
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	return problems


## Wirkt nur mit Begleitern (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.COMPANION


func stacks_with_copies() -> bool:
	return false

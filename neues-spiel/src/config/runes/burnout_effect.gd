class_name BurnoutEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Opferglut (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe 3): Glutgeister
## erlöschen früher und explodieren dabei. Mehrere zählen nicht doppelt: Es gilt die stärkste
## Explosion (Anteil und Umkreis) und die kürzeste Lebensdauer.

## Nach so vielen Millisekunden erlischt ein Geist (größer als 0). Beispiel: 6000.
@export var lifetime_ms: float = 6000.0
## Schaden der Explosion in Prozent eines Stoßes (größer als 0). Beispiel: 150.
@export var explosion_percent: float = 150.0
## Umkreis der Explosion (größer als 0). Beispiel: 90.
@export var radius_px: float = 90.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_burnout(lifetime_ms, explosion_percent, radius_px)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_burnout(lifetime_ms, explosion_percent, radius_px)


func validate() -> Array[String]:
	var problems: Array[String] = []
	for positive_name: String in ["lifetime_ms", "explosion_percent", "radius_px"]:
		problems.append_array(
			ConfigChecks.find_positive_problems(positive_name, get(positive_name))
		)
	return problems


## Wirkt nur mit Begleitern (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.COMPANION


## Mehrere zählen nicht doppelt: Glaskern und Gefräßig verdoppeln die Wirkung nicht.
func stacks_with_copies() -> bool:
	return false

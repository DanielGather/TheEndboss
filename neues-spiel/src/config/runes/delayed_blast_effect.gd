class_name DelayedBlastEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Zeitzünder (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe 4): Das Geschoss
## bleibt im ersten Ziel stecken und explodiert später mit mehr Schaden im Umkreis. Preis: kein
## Durchschlag, kein sofortiger Treffer (auch keine Explosion von Glutbersten, kein Zerfallen in
## Splitter). Mehrere zählen nicht doppelt: Es gelten die stärkste Explosion, der größte Umkreis und
## die längste Verzögerung.

## So viele Millisekunden nach dem Einschlag explodiert es (größer als 0). Beispiel: 1000.
@export var delay_ms: float = 1000.0
## Schaden der Explosion in Prozent des Treffers (größer als 0). Beispiel: 140.
@export var damage_percent: float = 140.0
## Umkreis der Explosion (größer als 0). Beispiel: 70.
@export var radius_px: float = 70.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_delayed_blast(delay_ms, damage_percent, radius_px)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_delayed_blast(delay_ms, damage_percent, radius_px)


func validate() -> Array[String]:
	var problems: Array[String] = []
	for positive_name: String in ["delay_ms", "damage_percent", "radius_px"]:
		problems.append_array(
			ConfigChecks.find_positive_problems(positive_name, get(positive_name))
		)
	return problems


## Wirkt nur mit Geschossen (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.PROJECTILE


## Mehrere zählen nicht doppelt: Glaskern und Gefräßig verdoppeln die Wirkung nicht.
func stacks_with_copies() -> bool:
	return false

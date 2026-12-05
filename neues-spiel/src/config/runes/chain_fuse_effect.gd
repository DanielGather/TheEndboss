class_name ChainFuseEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Kettenzündung (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe 4): Eine
## explodierende Runenmine zündet alle Minen im Umkreis; jede so gezündete macht mehr Schaden.
## Mehrere zählen nicht doppelt: Es gelten der größte Umkreis und der größte Zuschlag.

## Umkreis, in dem eine explodierende Mine weitere zündet (größer als 0). Beispiel: 150.
@export var radius_px: float = 150.0
## So viel Prozent mehr Schaden macht eine so gezündete Mine (ab 0). Beispiel: 10.
@export var bonus_percent: float = 10.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_chain_fuse(radius_px, bonus_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_chain_fuse(radius_px, bonus_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("radius_px", radius_px)
	problems.append_array(ConfigChecks.find_non_negative_problems("bonus_percent", bonus_percent))
	return problems


## Wirkt nur mit Fallen (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.TRAP


## Mehrere zählen nicht doppelt: Glaskern und Gefräßig verdoppeln die Wirkung nicht.
func stacks_with_copies() -> bool:
	return false

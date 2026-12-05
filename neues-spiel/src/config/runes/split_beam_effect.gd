class_name SplitBeamEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Streulicht (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe 2): Der Strahl
## spaltet sich auf weitere Ziele, die einen Teil des Takts nehmen; die Nebenziele heizen nicht auf.
## Mehrere zählen nicht doppelt: Es gilt die meisten Ziele und der höchste Anteil.

## So viele weitere Ziele trifft der Strahl (ab 1). Beispiel: 2.
@export var extra_targets: int = 1
## Schaden eines Nebenstrahls in Prozent des Takts ohne Aufheizen (über 0). Beispiel: 40.
@export var damage_percent: float = 40.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_split_beam(extra_targets, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_split_beam(extra_targets, damage_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("damage_percent", damage_percent)
	if extra_targets < 1:
		problems.append("extra_targets muss mindestens 1 sein (ist %d)." % extra_targets)
	return problems


## Wirkt nur mit einem Strahl (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.CHANNEL


## Mehrere zählen nicht doppelt: Glaskern und Gefräßig verdoppeln die Wirkung nicht.
func stacks_with_copies() -> bool:
	return false

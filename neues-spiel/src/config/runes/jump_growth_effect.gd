class_name JumpGrowthEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Überspannung (PRD Kettenblitz/Pulsschlag 6, Etappe 7): Jeder Sprung des
## Kettenblitzes macht mehr Schaden als der vorige statt weniger; dafür macht der erste Treffer
## (samt Gabeln) weniger. Die Sprünge wachsen vom Schaden des ersten Treffers ohne diesen Abzug.
## Im Boss-Kampf wachsen auch die erneuten Einschläge im selben Ziel so. Gegen einen Boss allein
## ohne Sprungziel lohnt sie sich also kaum, in einer Menge sehr. Mehrere zählen nicht doppelt: Es
## gilt der größte Zuschlag und der größte Abzug.

## Zuschlag je Sprung auf den Schaden des vorigen in Prozent (über 0). Beispiel: 10.
@export var growth_percent: float = 5.0
## Abzug vom ersten Treffer in Prozent (0 bis unter 100). Beispiel: 30.
@export var first_hit_price_percent: float = 30.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_jump_growth(growth_percent, first_hit_price_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_jump_growth(growth_percent, first_hit_price_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("growth_percent", growth_percent)
	if first_hit_price_percent < 0.0 or first_hit_price_percent >= 100.0:
		problems.append(
			(
				"first_hit_price_percent muss von 0 bis unter 100 liegen (ist %s)."
				% first_hit_price_percent
			)
		)
	return problems


## Wirkt nur mit einer Kette (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.CHAIN


## Ohne den Abzug vom ersten Treffer (Entfesselt).
func without_price() -> AbilityUpgradeEffect:
	var free := duplicate() as JumpGrowthEffect
	free.first_hit_price_percent = 0.0
	return free


## Mehrere zählen nicht doppelt: Glaskern und Gefräßig verdoppeln weder Wirkung noch Preis.
func stacks_with_copies() -> bool:
	return false

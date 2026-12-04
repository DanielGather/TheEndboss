class_name LifeScalingDamageEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Blutmagie (PRD Kettenblitz/Pulsschlag 6, Etappe 9): Ein Teil des maximalen
## Lebens zählt als Angriffsschaden, jeder Treffer nimmt ihn mit seinem Schadensfaktor mit (PRD
## 4.3); dafür sinkt der Anteil aus dem Angriffsschaden selbst. Der Preis steht im Effekt, nicht
## in der Rune: Er trifft nur den Angriffsschaden, nicht den Anteil aus dem Leben (Blutpakt erlässt
## ihn nicht). Mehrere zählen nicht doppelt: Es gilt der größte Anteil und der größte Preis.

## So viel Prozent des maximalen Lebens zählen als Angriffsschaden (über 0). Beispiel: 3.
@export var life_percent: float = 2.0
## Um so viel Prozent sinkt der Anteil aus dem Angriffsschaden (0 bis 90). Beispiel: 40.
@export var attack_price_percent: float = 40.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_life_damage(life_percent, attack_price_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_life_damage(life_percent, attack_price_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("life_percent", life_percent)
	problems.append_array(
		ConfigChecks.find_range_problems("attack_price_percent", attack_price_percent, 0.0, 90.0)
	)
	return problems


## Ohne den Abzug vom Anteil aus dem Angriffsschaden (Entfesselt).
func without_price() -> AbilityUpgradeEffect:
	var free := duplicate() as LifeScalingDamageEffect
	free.attack_price_percent = 0.0
	return free


## Mehrere zählen nicht doppelt: Glaskern und Gefräßig verdoppeln weder Wirkung noch Preis.
func stacks_with_copies() -> bool:
	return false

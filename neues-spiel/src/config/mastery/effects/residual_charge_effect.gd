class_name ResidualChargeEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Restladung" (Rang 6, PRD Talentbäume der Zauber 5): Trifft kein Treffer eines
## Wurfs kritisch, ist die Abklingzeit danach kürzer (die laufende, um einen Anteil der vollen). Mit
## einer Rune ohne Krits (Kalte Präzision) gilt das für jeden Wurf.

@export_group("Restladung")
## Um so viel Prozent der vollen Abklingzeit wird die laufende kürzer (größer als 0, höchstens
## 100). Beispiel: 15.
@export var cooldown_percent: float = 15.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.chain_talents
	talents.residual_cooldown_percent = maxf(talents.residual_cooldown_percent, cooldown_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_residual_charge(cooldown_percent)


func validate() -> Array[String]:
	return _find_percent_problems(cooldown_percent)

class_name ResupplyEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Nachschub" (Rang 3, PRD Talentbäume der Zauber 7.4): Zündet eine Mine durch
## Berührung, ist die Abklingzeit des Legens sofort um; höchstens einmal je Sperrzeit. Nur am
## Hauptzauber (der ausgelöste Zweitzauber hat keine Abklingzeit).

@export_group("Nachschub")
## Höchstens einmal je so vielen Millisekunden (größer als 0). Beispiel: 1000.
@export var lockout_ms: float = 1000.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.resupply_lockout_ms = maxf(talents.resupply_lockout_ms, lockout_ms)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.describe_resupply(lockout_ms)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("lockout_ms", lockout_ms)

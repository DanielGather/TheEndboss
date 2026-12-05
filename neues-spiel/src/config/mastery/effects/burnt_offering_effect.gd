class_name BurntOfferingEffect
extends AbilityUpgradeEffect
## Glutgeister-Talent "Brandopfer" (Rang 2, PRD Talentbäume der Zauber 7.3): Jeder Stoß kostet den
## Geist Lebenszeit und macht dafür mehr Schaden.

@export_group("Brandopfer")
## So viele Millisekunden Lebenszeit kostet ein Stoß (größer als 0). Beispiel: 1000.
@export var cost_ms: float = 1000.0
## So viel Prozent mehr Schaden je Stoß (größer als 0). Beispiel: 40.
@export var damage_percent: float = 40.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.offering_cost_ms = maxf(talents.offering_cost_ms, cost_ms)
	talents.offering_damage_percent = maxf(talents.offering_damage_percent, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.describe_offering(cost_ms, damage_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("cost_ms", cost_ms)
	problems.append_array(ConfigChecks.find_positive_problems("damage_percent", damage_percent))
	return problems

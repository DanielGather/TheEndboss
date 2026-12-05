class_name BroadFrontEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Breite Front" (Rang 5 nach Gewitterwand, PRD Talentbäume der Zauber 5): Die
## Linie der Gewitterwand ist breiter, und der Zustand ihrer Treffer (beim Blitz der Schock) hält
## länger (`AbilityHit.status_duration_factor`).

@export_group("Breite Front")
## Faktor auf die Breite der Linie (größer als 0). Beispiel: 2 = doppelt so breit.
@export var width_factor: float = 2.0
## Faktor auf die Dauer des Zustands aus den Treffern der Linie (größer als 0). Beispiel: 2.
@export var status_duration_factor: float = 2.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.chain_talents
	talents.wall_width_factor = maxf(talents.wall_width_factor, width_factor)
	talents.wall_status_duration_factor = maxf(
		talents.wall_status_duration_factor, status_duration_factor
	)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_broad_front(width_factor, status_duration_factor)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("width_factor", width_factor)
	problems.append_array(
		ConfigChecks.find_positive_problems("status_duration_factor", status_duration_factor)
	)
	return problems

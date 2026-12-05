class_name StaticChargeEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Statik" (Rang 2, PRD Talentbäume der Zauber 5): In Bewegung lädt sich die
## Figur auf. Je volle Stufe gelaufener Strecke seit dem letzten Wurf macht der nächste Wurf mehr
## Schaden, höchstens bis zur Obergrenze; der Wurf verbraucht die Ladung.

@export_group("Statik")
## Strecke je Stufe in Einheiten (größer als 0). Beispiel: 100.
@export var step_px: float = 100.0
## Zuschlag auf den Schaden je volle Stufe in Prozent (größer als 0, höchstens 100). Beispiel: 4.
@export var percent_per_step: float = 4.0
## Höchster Zuschlag in Prozent, die volle Ladung (größer als 0). Beispiel: 20.
@export var max_percent: float = 20.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.chain_talents
	talents.static_step_px = step_px
	talents.static_percent_per_step = percent_per_step
	talents.static_max_percent = max_percent


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_static_charge(
		step_px, percent_per_step, max_percent
	)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("step_px", step_px)
	problems.append_array(_find_percent_problems(percent_per_step))
	problems.append_array(ConfigChecks.find_positive_problems("max_percent", max_percent))
	return problems

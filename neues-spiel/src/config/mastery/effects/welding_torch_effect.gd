class_name WeldingTorchEffect
extends AbilityUpgradeEffect
## Glutstrahl-Form "Schweißbrenner" (Rang 4, PRD Talentbäume der Zauber 7.2): Der Strahl wird
## zur Stichflamme: kürzer, ein Kegel zum Ziel, schnelleres Aufheizen. Jeder Gegner im Kegel nimmt
## den Takt mit der Hitze des Ziels als Nebentakt (eigener Krit-Wurf, Zustand des Strahls).

@export_group("Schweißbrenner")
## Reichweite in Prozent (größer als 0, höchstens 100). Beispiel: 50 (380 → 190).
@export var range_percent: float = 50.0
## Ganze Öffnung des Kegels in Grad (größer als 0, unter 180). Beispiel: 30.
@export var cone_deg: float = 30.0
## Faktor auf das Tempo des Aufheizens (mindestens 1). Beispiel: 2 (eine Stufe je 0,25 s).
@export var heat_factor: float = 2.0
## Höchstens so viele Gegner je Takt, das Ziel mitgezählt (mindestens 1). Beispiel: 8.
@export var max_targets: int = 8


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	talents.form = EmberBeamTalents.Form.WELDING_TORCH
	talents.torch_range_percent = minf(talents.torch_range_percent, range_percent)
	talents.torch_cone_deg = maxf(talents.torch_cone_deg, cone_deg)
	talents.torch_heat_factor = maxf(talents.torch_heat_factor, heat_factor)
	talents.torch_max_targets = maxi(talents.torch_max_targets, max_targets)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.forms.describe_torch(
		range_percent, cone_deg, heat_factor, max_targets
	)


func validate() -> Array[String]:
	var problems := _find_percent_problems(range_percent)
	if cone_deg <= 0.0 or cone_deg >= 180.0:
		problems.append("cone_deg muss zwischen 0 und 180 liegen (ist %s)." % cone_deg)
	if heat_factor < 1.0 or max_targets < 1:
		problems.append(
			(
				"heat_factor mindestens 1, max_targets mindestens 1 (%s, %d)."
				% [heat_factor, max_targets]
			)
		)
	return problems

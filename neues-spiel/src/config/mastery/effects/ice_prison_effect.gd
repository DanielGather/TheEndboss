class_name IcePrisonEffect
extends AbilityUpgradeEffect
## Meisterkarte "Eiskerker" (nach Gletscher und Meisterkarte, PRD Talentbäume der Zauber 7.1): Statt
## einer Wand schließt sich ein Eisring um das Ende der Bahn; wer ihn berührt oder in ihm steht,
## steht still. Stufe 2: mehr Schaden je Nebentakt.

@export_group("Eiskerker")
## Umkreis des Eisrings in Einheiten (größer als 0). Beispiel: 90.
@export var ring_radius_px: float = 90.0
## Schaden je Nebentakt in Prozent des Lanzentreffers (0 = wie der Gletscher, sonst höchstens
## 100). Beispiel: 30.
@export var tick_percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.ring_radius_px = maxf(talents.ring_radius_px, ring_radius_px)
	talents.wall_tick_percent = maxf(talents.wall_tick_percent, tick_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.forms.describe_ice_prison(ring_radius_px, tick_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("ring_radius_px", ring_radius_px)
	if tick_percent != 0.0:
		problems.append_array(_find_percent_problems(tick_percent))
	return problems

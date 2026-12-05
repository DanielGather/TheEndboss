class_name BlackHoleEffect
extends AbilityUpgradeEffect
## Meisterkarte "Schwarzes Loch" (nach Implosion und Meisterkarte, PRD Talentbäume der Zauber 6):
## Der Mittelschlag der Implosion hält jeden Getroffenen fest (er läuft nicht, greift aber an); auf
## Stufe 2 länger, und jeder Treffer des Pulsschlags macht an Festgehaltenen mehr.

@export_group("Schwarzes Loch")
## So lange hält der Mittelschlag fest, in Millisekunden (größer als 0). Beispiel: 500.
@export var hold_ms: float = 500.0
## So viel Prozent mehr Schaden nehmen Festgehaltene vom Pulsschlag (0 oder mehr). Beispiel: 25.
@export var held_damage_bonus_percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.pulse_talents
	talents.hold_ms = maxf(talents.hold_ms, hold_ms)
	talents.held_damage_bonus_percent = maxf(
		talents.held_damage_bonus_percent, held_damage_bonus_percent
	)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.forms.describe_black_hole(hold_ms, held_damage_bonus_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("hold_ms", hold_ms)
	problems.append_array(
		ConfigChecks.find_non_negative_problems(
			"held_damage_bonus_percent", held_damage_bonus_percent
		)
	)
	return problems

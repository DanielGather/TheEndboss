class_name GlyphBanEffect
extends AbilityUpgradeEffect
## Meisterkarte "Glyphenbann" des Glyphenkreises (PRD Talentbäume der Zauber 7.4): Gegner im Inneren
## eines Rings stehen still, bis eine Mine des Rings zündet (höchstens eine Zeit nach dem Legen des
## Rings). Stufe 2: Die kleinen Minen machen mehr Schaden.

@export_group("Glyphenbann")
## Höchstens so lange nach dem Legen des Rings hält der Bann, in Millisekunden (größer als 0).
## Beispiel: 2000.
@export var max_hold_ms: float = 2000.0
## So lange steht ein Gegner noch, wenn der Ring bricht oder er ihn verlässt (größer als 0).
## Beispiel: 150.
@export var step_ms: float = 150.0
## Schaden der kleinen Minen in Prozent der Mine (0 = wie der Glyphenkreis, sonst größer als 0,
## höchstens 100). Beispiel: 60 auf Stufe 2.
@export var ring_damage_percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.ban_max_ms = maxf(talents.ban_max_ms, max_hold_ms)
	talents.ban_step_ms = maxf(talents.ban_step_ms, step_ms)
	talents.ring_damage_percent = maxf(talents.ring_damage_percent, ring_damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.forms.describe_glyph_ban(max_hold_ms, ring_damage_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("max_hold_ms", max_hold_ms)
	problems.append_array(ConfigChecks.find_positive_problems("step_ms", step_ms))
	if ring_damage_percent != 0.0:
		problems.append_array(_find_percent_problems(ring_damage_percent))
	return problems

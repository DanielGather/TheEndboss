class_name SurfImpactEffect
extends ImpactEffect
## Pulsschlag-Talent "Brandung" (Rang 3, PRD Talentbäume der Zauber 6): der Aufprall des
## Feuerball-Talents (`EnemyImpact`) für Gegner, die der Puls bewegt hat. Prallt einer gegen einen
## anderen, nehmen beide den Anteil seines Treffers; jeder höchstens einmal je `cooldown_ms`. Die
## Zahlen stehen in den Feldern von `ImpactEffect`.


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.pulse_talents.surf = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.describe_surf(damage_percent, cooldown_ms)

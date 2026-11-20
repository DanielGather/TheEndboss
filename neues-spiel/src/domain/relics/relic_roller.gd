class_name RelicRoller
extends RefCounted
## Würfelt eine Relikt-Instanz (PRD_Sockel_Praegen 4.2): je Wert ein normierter Wurf `t`,
## gleichverteilt von 0 bis 1. Rein: Zufall als Parameter. Den Wert macht `RelicRollDef.value_for`.


## Die Würfe einer neuen Instanz (je `rolls`-Eintrag ein `t`).
static func roll_instance(relic: RelicDef, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var rolls_t := PackedFloat32Array()
	for roll_def in relic.rolls:
		rolls_t.append(rng.randf())
	return rolls_t

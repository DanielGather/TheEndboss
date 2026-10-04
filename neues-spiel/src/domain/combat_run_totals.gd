class_name CombatRunTotals
extends RefCounted
## Was ein einzelner Dungeon-Lauf oder Boss-Kampf zu den All-Time-Zählern beiträgt
## (CombatRunTotals in accountStats.ts). Ein Boss-Kampf hat keine Dungeon-Kills. Nach `create` wird
## das Objekt nie verändert.

## Verursachter Schaden des Laufs. Nie negativ.
var damage_dealt: float
## Besiegte Dungeon-Gegner des Laufs. Nie negativ.
var dungeon_kills: int


static func create(damage: float, kills: int) -> CombatRunTotals:
	assert(damage >= 0.0, "Der Schaden eines Laufs ist nie negativ: %f" % damage)
	assert(kills >= 0, "Die Kills eines Laufs sind nie negativ: %d" % kills)
	var run_totals := CombatRunTotals.new()
	run_totals.damage_dealt = damage
	run_totals.dungeon_kills = kills
	return run_totals

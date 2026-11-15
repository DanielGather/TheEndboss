class_name CombatRunTotals
extends RefCounted
## Was ein einzelner Dungeon-Lauf oder Boss-Kampf zu den All-Time-Zählern beiträgt
## (CombatRunTotals in accountStats.ts). Ein Boss-Kampf hat keine Dungeon-Kills, aber eigene
## (`boss_kills`, für das Charakter-Level). Nach `create` wird das Objekt nie verändert.

## Verursachter Schaden des Laufs. Nie negativ.
var damage_dealt: float
## Besiegte Dungeon-Gegner des Laufs. Nie negativ.
var dungeon_kills: int
## Aktive Spielzeit des Laufs oder Kampfes in Millisekunden (gedeckelte Deltas, ohne Pause). Nie
## negativ.
var active_time_ms: int
## Laufzeit eines Dungeon-Laufs in Millisekunden; bei einem Boss-Kampf 0. Nie negativ.
var dungeon_survival_ms: int
## Kills je Fähigkeit (`AbilityHit.source_ability_id`) für die Talentbäume, im Dungeon wie im
## Boss-Kampf. Kills ohne zuordenbare Quelle fehlen.
var kills_by_ability: Dictionary[StringName, int]
## Besiegte Ziele eines Boss-Kampfs (der Boss, beim Seelenhirten auch Opferseelen und Schildträger);
## im Dungeon 0. Zählt nur für das Charakter-Level, nicht für die Dungeon-Statistik.
var boss_kills: int


static func create(
	damage: float,
	kills: int,
	active_ms: int = 0,
	survival_ms: int = 0,
	ability_kills: Dictionary[StringName, int] = {},
	defeated_boss_targets: int = 0
) -> CombatRunTotals:
	assert(damage >= 0.0, "Der Schaden eines Laufs ist nie negativ: %f" % damage)
	assert(kills >= 0, "Die Kills eines Laufs sind nie negativ: %d" % kills)
	assert(active_ms >= 0, "Die Spielzeit eines Laufs ist nie negativ: %d" % active_ms)
	assert(survival_ms >= 0, "Die Laufzeit eines Laufs ist nie negativ: %d" % survival_ms)
	assert(
		defeated_boss_targets >= 0, "Die Boss-Kills sind nie negativ: %d" % defeated_boss_targets
	)
	var run_totals := CombatRunTotals.new()
	run_totals.damage_dealt = damage
	run_totals.dungeon_kills = kills
	run_totals.active_time_ms = active_ms
	run_totals.dungeon_survival_ms = survival_ms
	run_totals.kills_by_ability = ability_kills
	run_totals.boss_kills = defeated_boss_targets
	return run_totals


## Alle Kills des Laufs oder Kampfs, egal welche Fähigkeit (Gesamt-Kills des Charakter-Levels).
func get_all_kills() -> int:
	return dungeon_kills + boss_kills

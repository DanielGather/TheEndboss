class_name DungeonRunResult
extends RefCounted
## Das Ergebnis eines beendeten Dungeon-Laufs (`DungeonRunResult` in DungeonWorld.ts in TheIdle):
## wie er ausging, wie lange er lief, welches Level, wie viele Kills, wie viel Schaden und welche
## Beute (Item-ID → Menge, egal wie er endet). Gebucht wird es erst am Ende
## (`GameState.collect_dungeon_loot`, `record_combat_totals`). Nach `create` nie verändert.

var ending: DungeonRun.Ending
var elapsed_seconds: float
var level: int
var kills: int
## Summe des verursachten Schadens aller Fähigkeiten (dieselbe Zahl wie für den Lebensraub).
var damage_dealt: float
var loot: Dictionary[String, int]


static func create(
	run_ending: DungeonRun.Ending,
	run_elapsed_seconds: float,
	run_level: int,
	run_kills: int,
	run_damage_dealt: float,
	run_loot: Dictionary[String, int]
) -> DungeonRunResult:
	var result := DungeonRunResult.new()
	result.ending = run_ending
	result.elapsed_seconds = run_elapsed_seconds
	result.level = run_level
	result.kills = run_kills
	result.damage_dealt = run_damage_dealt
	result.loot = run_loot
	return result

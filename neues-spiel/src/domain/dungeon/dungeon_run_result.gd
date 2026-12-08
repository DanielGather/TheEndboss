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
## Kills je Fähigkeit (`AbilityHit.source_ability_id`); Kills ohne zuordenbare Quelle fehlen.
var kills_by_ability: Dictionary[StringName, int]
## Gold aus eingesammelten Gold-Kugeln (Goldader); gebucht wie das Gold der Truhen.
var orb_gold: int = 0
## Die eingesammelte Ausrüstung (PRD Item-Affixe 4.6); gebucht am Ende des Laufs, auch nach dem
## Tod.
var gear: Array[GearDrop] = []
## Die Meilenstein-Zähler des Laufs (PRD Karten, Builds und Entwicklungen 10.5): Der Lauf zählt für
## seinen Start-Zauber und für jede Option, die am Ende auf ihrer Maximalstufe stand.
var milestones: MilestoneStats = MilestoneStats.create()


static func create(
	run_ending: DungeonRun.Ending,
	run_elapsed_seconds: float,
	run_level: int,
	run_kills: int,
	run_damage_dealt: float,
	run_loot: Dictionary[String, int],
	run_kills_by_ability: Dictionary[StringName, int] = {}
) -> DungeonRunResult:
	var result := DungeonRunResult.new()
	result.ending = run_ending
	result.elapsed_seconds = run_elapsed_seconds
	result.level = run_level
	result.kills = run_kills
	result.damage_dealt = run_damage_dealt
	result.loot = run_loot
	result.kills_by_ability = run_kills_by_ability
	return result

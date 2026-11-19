class_name SimulationColumn
extends RefCounted
## Eine Spalte der Simulations-Tabelle (PRD Balancing-Simulation 3): ein Dungeon oder ein Boss auf
## einer Stufe, in derselben Reihenfolge und mit denselben Namen wie die Balancing-Leiter
## (`LadderRow`). Weiß, wie oft eine Zelle gerechnet wird und wie ein Durchlauf läuft. Nach
## `create` nie verändert.

enum Kind { DUNGEON, BOSS }

## Dungeon oder Boss.
var kind: Kind
## `DungeonDef.id` oder `BossEncounterConfig.boss_id`.
var content_id: String
## Die Stufe.
var tier: int
## Der Name in der Kopfzeile, z. B. "Krypta 2" oder "Warlock 4".
var display_name: String


static func create(
	column_kind: Kind, column_content_id: String, column_tier: int, column_name: String
) -> SimulationColumn:
	var column := SimulationColumn.new()
	column.kind = column_kind
	column.content_id = column_content_id
	column.tier = column_tier
	column.display_name = column_name
	return column


## Alle Spalten: jeder Dungeon (nach `sort_order`) mit seinen Stufen, dann jeder Boss mit seinen
## Stufen, wie die Balancing-Leiter.
static func build_all(content: GameContent) -> Array[SimulationColumn]:
	var columns: Array[SimulationColumn] = []
	for dungeon in content.dungeon.get_dungeons_sorted():
		var last_tier := dungeon.max_tier
		if last_tier == 0:
			last_tier = dungeon.min_tier + content.balancing.unlimited_dungeon_tiers_shown - 1
		for tier in range(dungeon.min_tier, last_tier + 1):
			columns.append(
				create(Kind.DUNGEON, dungeon.id, tier, "%s %d" % [dungeon.display_name, tier])
			)
	for encounter in content.boss_encounters:
		if encounter.tiers == null:
			continue
		for tier in range(1, encounter.tiers.get_tier_count() + 1):
			columns.append(
				create(Kind.BOSS, encounter.boss_id, tier, "%s %d" % [encounter.display_name, tier])
			)
	return columns


## Wie viele Durchläufe eine Zelle dieser Spalte hat (Bosse und Dungeons getrennt).
func get_runs_per_cell(assumptions: SimulationAssumptionsConfig) -> int:
	if kind == Kind.DUNGEON:
		return assumptions.dungeon_runs_per_cell
	return assumptions.runs_per_cell


## Ein Durchlauf der Figur in dieser Spalte mit diesem Seed; `null`, wenn der Inhalt fehlt.
func run_once(
	fighter: SimulatedFighter, content: GameContent, run_seed: int
) -> SimulationRunResult:
	if kind == Kind.DUNGEON:
		return DungeonSimulationRunner.run_dungeon(content_id, tier, fighter, content, run_seed)
	return BossSimulationRunner.run_boss(content_id, tier, fighter, content, run_seed)

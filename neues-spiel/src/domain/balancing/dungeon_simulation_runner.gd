class_name DungeonSimulationRunner
extends RefCounted
## Der Einstieg der Dungeon-Simulation (PRD Balancing-Simulation 2.4): ein Lauf der Figur durch
## einen Dungeon auf einer Stufe mit festem Seed (`DungeonRunSimulation`), oder viele mit ihrer
## Auswertung. Gleicher Seed, gleiches Ergebnis. Reine Funktionen (Regel 5); läuft ohne Szene.


## Ein Lauf der Figur durch diesen Dungeon (`DungeonDef.id`) auf dieser Stufe. `null`, wenn es den
## Dungeon oder die Stufe nicht gibt.
static func run_dungeon(
	dungeon_id: String, tier: int, fighter: SimulatedFighter, content: GameContent, run_seed: int
) -> SimulationRunResult:
	var dungeon := content.dungeon.get_dungeon(dungeon_id)
	if dungeon == null or content.simulation == null or not dungeon.has_tier(tier):
		return null
	return DungeonRunSimulation.create(dungeon, tier, fighter, content, run_seed).run()


## `runs` Läufe mit den Seeds `first_seed` bis `first_seed + runs - 1` und ihre Auswertung (PRD
## 2.3, Schritt 2 bis 4). Ohne Dungeon eine leere Auswertung.
static func run_many(
	dungeon_id: String,
	tier: int,
	fighter: SimulatedFighter,
	content: GameContent,
	runs: int,
	first_seed: int = 0
) -> SimulationSummary:
	var results: Array[SimulationRunResult] = []
	for run_index in runs:
		var result := run_dungeon(dungeon_id, tier, fighter, content, first_seed + run_index)
		if result == null:
			break
		results.append(result)
	return SimulationSummary.from_results(results)

class_name BossSimulationRunner
extends RefCounted
## Der Einstieg der Boss-Simulation (PRD Balancing-Simulation 1 und 2): legt den echten Boss-Zustand
## mit den Faktoren seiner Stufe an (wie die Arena: `BossTierCalc`, Startposition aus der
## `ArenaConfig`) und lässt einen Kampf mit festem Seed laufen. Gleicher Seed, gleiches Ergebnis.
## Reine Funktionen (Regel 5); läuft ohne Szene.


## Ein Kampf der Figur gegen diesen Boss (`boss_id` wie in `BossEncounterConfig`) auf dieser Stufe.
## `null`, wenn es den Boss nicht gibt oder er nicht simuliert werden kann.
static func run_boss(
	boss_id: String, tier: int, fighter: SimulatedFighter, content: GameContent, run_seed: int
) -> BossRunResult:
	var encounter := find_encounter(boss_id, content)
	if encounter == null or content.simulation == null:
		return null
	var modifiers := BossTierCalc.compute_modifiers(encounter.tiers, tier, content.boss_affixes)
	var boss := create_boss(boss_id, modifiers, content.simulation)
	if boss == null:
		return null
	return BossFightSimulation.create(boss, fighter, modifiers, content.simulation, run_seed).run()


## Der Boss der Simulation mit den Configs seiner Szene; `null` für einen unbekannten Boss.
static func create_boss(
	boss_id: String, modifiers: BossTierModifiers, assumptions: SimulationAssumptionsConfig
) -> SimulatedBoss:
	var start := assumptions.arena_config.get_boss_start_position()
	match boss_id:
		"warlock":
			return SimulatedWarlock.create(
				assumptions.warlock_gameplay, assumptions.warlock_visual, start, modifiers
			)
	return null


## Die Begegnung mit dieser `boss_id`, oder `null`.
static func find_encounter(boss_id: String, content: GameContent) -> BossEncounterConfig:
	for encounter in content.boss_encounters:
		if encounter.boss_id == boss_id:
			return encounter
	return null

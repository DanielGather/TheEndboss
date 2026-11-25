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
) -> SimulationRunResult:
	var encounter := find_encounter(boss_id, content)
	if encounter == null or content.simulation == null:
		return null
	var modifiers := BossTierCalc.compute_modifiers(encounter.tiers, tier, content.boss_affixes)
	var boss := create_boss(boss_id, modifiers, fighter, content)
	if boss == null:
		return null
	return BossFightSimulation.create(boss, fighter, modifiers, content.simulation, run_seed).run()


## `runs` Kämpfe mit den Seeds `first_seed` bis `first_seed + runs - 1` und ihre Auswertung (PRD
## 2.3, Schritt 2 bis 4). Ohne simulierbaren Boss eine leere Auswertung.
static func run_many(
	boss_id: String,
	tier: int,
	fighter: SimulatedFighter,
	content: GameContent,
	runs: int,
	first_seed: int = 0
) -> SimulationSummary:
	var results: Array[SimulationRunResult] = []
	for run_index in runs:
		var result := run_boss(boss_id, tier, fighter, content, first_seed + run_index)
		if result == null:
			break
		results.append(result)
	return SimulationSummary.from_results(results)


## Der Boss der Simulation mit den Configs seiner Szene; `null` für einen unbekannten Boss. Der
## Seelenhirte und der Deathknight bekommen wie in der Arena das Profil der Figur beim Kampfstart.
static func create_boss(
	boss_id: String, modifiers: BossTierModifiers, fighter: SimulatedFighter, content: GameContent
) -> SimulatedBoss:
	var assumptions := content.simulation
	var start := assumptions.arena_config.get_boss_start_position()
	var profile := PlayerCombatProfile.from_stats(
		fighter.final_stats, content.character_config, assumptions.fireball_config.base_cooldown_s
	)
	match boss_id:
		"warlock":
			return SimulatedWarlock.create(
				assumptions.warlock_gameplay, assumptions.warlock_visual, start, modifiers
			)
		"deathknight":
			return SimulatedDeathknight.create(
				assumptions.deathknight_config, start, modifiers, profile.max_hp
			)
		"soul_shepherd":
			return SimulatedSoulShepherd.create(
				assumptions.soul_shepherd_gameplay,
				assumptions.soul_shepherd_visual,
				start,
				profile,
				modifiers
			)
		"archivist":
			return SimulatedArchivist.create(
				assumptions.archivist_gameplay,
				assumptions.archivist_visual,
				start,
				profile,
				modifiers,
				assumptions.maze_escape_chance
			)
	return null


## Die Begegnung mit dieser `boss_id`, oder `null`.
static func find_encounter(boss_id: String, content: GameContent) -> BossEncounterConfig:
	for encounter in content.boss_encounters:
		if encounter.boss_id == boss_id:
			return encounter
	return null

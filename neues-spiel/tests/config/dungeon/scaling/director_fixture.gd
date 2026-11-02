class_name DirectorFixture
extends RefCounted
## Test-Hilfe für den Director (PRD 7): Pool-Einträge, Planer und ein Director mit
## klaren Zahlen (1 Credit pro Sekunde, Takt 1000 ms, keine Schonfrist), die ein Test ändert.


static func build_entry(
	enemy_id: String = "skeleton_melee", weight: float = 1.0, pack_min: int = 1, pack_max: int = 1
) -> EnemyPoolEntry:
	var entry := EnemyPoolEntry.new()
	entry.enemy_id = enemy_id
	entry.weight = weight
	entry.pack_min = pack_min
	entry.pack_max = pack_max
	return entry


## Ein Director ohne Zuwachs durch Kurven: 1 Credit/s, Takt 1 s, kein Startguthaben, keine
## Schonfrist, bis zu 4 Käufe je Takt, alle Seiten.
static func build_director() -> DirectorConfig:
	var director := ScalingFixture.build_director()
	director.tick_ms = 1000.0
	director.start_delay_sec = 0.0
	director.starting_credits = 0.0
	director.base_credits_per_sec = 1.0
	director.max_banked_credits = 60.0
	director.max_spawns_per_tick = 4
	director.spawn_sides = DirectorConfig.ALL_SIDES
	director.pack_spread_px = 60.0
	return director


## Ein Planer; `costs` je Eintrag (parallel zu `entries`).
static func build_planner(
	entries: Array[EnemyPoolEntry], costs: Array[float], director: DirectorConfig, tier: int = 1
) -> SpawnPlanner:
	return SpawnPlanner.create(
		entries, PackedFloat64Array(costs), director, build_no_elites(), tier
	)


## Elite-Werte ohne Elites: Tests des Directors, die nichts mit Elites zu tun haben, bekommen so
## genau die Credits, die sie rechnen (ein Elite kauft auf Kredit und verändert die Zahlen).
static func build_no_elites() -> EliteConfig:
	var elite := ScalingFixture.build_elite()
	elite.enabled = false
	return elite


static func seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


static func no_alive() -> Dictionary[String, int]:
	return {}

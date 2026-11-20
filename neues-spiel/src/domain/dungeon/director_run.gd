class_name DirectorRun
extends RefCounted
## Der Wellen-Director eines Laufs (`DirectorController`, PRD_Dungeon_Skalierung 7.3): Er führt das
## Credit-Konto und kauft im Takt `tick_ms` über den `SpawnPlanner`. Pro Takt kommen
## `Rate x tick_ms` Credits dazu (Rate = `base_credits_per_sec` mal Stufen-Kurve mal Zeit-Kurve),
## das Konto überschreitet nie `max_banked_credits`. Vor Ablauf von `start_delay_sec` geschieht
## nichts (kein Zuwachs, kein Kauf). Die Welt spawnt, was `advance` zurückgibt. Zustand eines
## Laufs, nie im Spielstand.

## Faktor der Relikte auf die Spawnrate (Krone des Schwarms, PRD_Relikte_Katalog 6.1).
var spawn_rate_mult: float = 1.0
var _director: DirectorConfig
var _planner: SpawnPlanner
var _tier: int = 1
var _credits: float = 0.0
var _ms_since_tick: float = 0.0
var _credits_multiplier: float = 1.0
var _overtime: OvertimeConfig = null


## Ein Director über den Pool der Stufe (Preise: `EnemyPoolEntry.get_cost`). Das Konto beginnt mit
## `starting_credits`.
static func create(
	director: DirectorConfig,
	elite: EliteConfig,
	entries: Array[EnemyPoolEntry],
	entry_costs: PackedFloat64Array,
	tier: int,
	modifiers: ActiveModifiers = null,
	overtime: OvertimeConfig = null
) -> DirectorRun:
	var run := DirectorRun.new()
	run._director = director
	var elite_chance_multiplier := 1.0
	if modifiers != null:
		run._credits_multiplier = modifiers.get_director_multiplier(
			ModifierEffect.DirectorKey.CREDITS_PER_SEC
		)
		elite_chance_multiplier = modifiers.get_director_multiplier(
			ModifierEffect.DirectorKey.ELITE_CHANCE
		)
	run._overtime = overtime
	run._planner = SpawnPlanner.create(
		entries, entry_costs, director, elite, tier, elite_chance_multiplier
	)
	run._tier = tier
	run._credits = minf(director.starting_credits, director.max_banked_credits)
	return run


## Die Credit-Rate pro Sekunde auf dieser Stufe nach `minutes` Minuten: `base_credits_per_sec` mal
## Stufen-Kurve mal Zeit-Kurve (PRD 7.3). Auch die Balancing-Vorschau rechnet damit.
static func compute_credits_per_second(
	director: DirectorConfig, tier: int, minutes: float
) -> float:
	return (
		director.base_credits_per_sec
		* director.credits_per_tier.evaluate(tier - 1)
		* director.credits_per_minute.evaluate(minutes)
	)


## Der Director für diesen Lauf mit dem Pool der Stufe und den Werten aus `enemy_scaling`; `null`,
## wenn der Dungeon nur feste Wellen hat.
static func create_for_dungeon(
	dungeon: DungeonDef,
	tier: int,
	content: DungeonContent,
	enemy_scaling: RunEnemyScaling,
	modifiers: ActiveModifiers
) -> DirectorRun:
	if not dungeon.uses_director():
		return null
	var pool := dungeon.get_enemy_pool(tier)
	var entry_costs := PackedFloat64Array()
	for entry in pool:
		entry_costs.append(entry.get_cost(content.get_enemy(entry.enemy_id)))
	return create(
		enemy_scaling.get_director(),
		enemy_scaling.get_elite(),
		pool,
		entry_costs,
		tier,
		modifiers,
		enemy_scaling.get_overtime()
	)


## Ersetzt die Druckphase, die den Zuwachs der Credits bestimmt.
func set_overtime(overtime: OvertimeConfig) -> void:
	_overtime = overtime


## Das Konto jetzt.
func get_credits() -> float:
	return _credits


## Ein Schritt (das gedeckelte Delta in Millisekunden) bei Laufzeit `elapsed_seconds` (schon um
## diesen Schritt weitergezählt). Gibt zurück, was in diesem Schritt zu spawnen ist (leer, solange
## kein Takt abläuft). Die Credit-Rate enthält die Faktoren der Modifikatoren und der
## Druckphase. Die Zahlen der Lebenden bleiben dem Aufrufer; Packs eines früheren Takts im
## selben Schritt zählt der Director mit.
func advance(
	elapsed_seconds: float,
	delta_ms: float,
	alive_by_enemy_id: Dictionary[String, int],
	total_alive: int,
	max_total_alive: int,
	rng: RandomNumberGenerator
) -> SpawnPlan:
	var step_plan := SpawnPlan.new()
	if not _director.enabled or elapsed_seconds < _director.start_delay_sec:
		return step_plan

	var alive := alive_by_enemy_id.duplicate()
	_ms_since_tick += delta_ms
	while _ms_since_tick >= _director.tick_ms:
		_ms_since_tick -= _director.tick_ms
		_credits = minf(
			_credits + _get_credits_per_tick(elapsed_seconds), _director.max_banked_credits
		)
		var tick_plan := _planner.plan(
			_credits,
			elapsed_seconds,
			alive,
			total_alive + step_plan.get_total_count(),
			max_total_alive,
			rng
		)
		_credits -= tick_plan.spent_credits
		for group in tick_plan.groups:
			alive[group.enemy_id] = alive.get(group.enemy_id, 0) + group.count
		step_plan.add_all(tick_plan)
	return step_plan


func _get_credits_per_tick(elapsed_seconds: float) -> float:
	var minutes := elapsed_seconds / RunEnemyScaling.SECONDS_PER_MINUTE
	var overtime_multiplier := 1.0
	if _overtime != null:
		overtime_multiplier = _overtime.get_credits_multiplier(elapsed_seconds)
	var credits_per_second := (
		compute_credits_per_second(_director, _tier, minutes)
		* _credits_multiplier
		* spawn_rate_mult
		* overtime_multiplier
	)
	return credits_per_second * _director.tick_ms / 1000.0

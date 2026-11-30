class_name RunSpawner
extends RefCounted
## Wer in einem Dungeon-Lauf erscheint und wo (`updateSpawning` in DungeonWorld.ts in TheIdle,
## PRD_Dungeon_Skalierung 7): Der Wellenplan (feste Ereignisse) und der Director (Pool) entscheiden,
## jeder Neue erscheint an einem Punkt am Rand. Feste Wellen kosten keine Credits, zählen aber zur
## Obergrenze. Ein Elite würfelt seine Affixe, bevor seine Werte entstehen (`PreparedEnemy`).
## Teilungen (Affix "Teilend") spawnen als normale Gegner. Die Entscheidungen treffen
## `SpawnSchedule`, `DirectorRun` und `EliteRoll`; dieser Baustein führt sie in die Horde aus.
## Zustand eines Laufs, nie im Spielstand.

var _horde: EnemyHorde
var _rng: RandomNumberGenerator
var _elite_rng: RandomNumberGenerator
var _config: DungeonConfig
var _content: DungeonContent
var _dungeon: DungeonDef
var _tier: int
var _enemy_scaling: RunEnemyScaling
var _modifiers: ActiveModifiers
var _boss_hook: BossHook
var _schedule: SpawnSchedule
var _director: DirectorRun


## Ein Spawner für diesen Lauf. `rng` würfelt Orte und Würfe der Gegner, `elite_rng` die Elite-Würfe
## (ein eigener Generator, damit sie den Hauptzufall nicht verschieben).
static func create(
	horde: EnemyHorde,
	rng: RandomNumberGenerator,
	elite_rng: RandomNumberGenerator,
	content: DungeonContent,
	dungeon: DungeonDef,
	tier: int,
	enemy_scaling: RunEnemyScaling,
	modifiers: ActiveModifiers,
	boss_hook: BossHook
) -> RunSpawner:
	var spawner := RunSpawner.new()
	spawner._horde = horde
	spawner._rng = rng
	spawner._elite_rng = elite_rng
	spawner._content = content
	spawner._config = content.dungeon_config
	spawner._dungeon = dungeon
	spawner._tier = tier
	spawner._enemy_scaling = enemy_scaling
	spawner._modifiers = modifiers
	spawner._boss_hook = boss_hook
	spawner._schedule = SpawnSchedule.create(dungeon.scripted_waves)
	spawner._director = DirectorRun.create_for_dungeon(
		dungeon, tier, content, enemy_scaling, modifiers
	)
	return spawner


## Die Obergrenze gleichzeitig lebender Gegner mit dem Faktor der Modifikatoren.
func get_max_total_alive() -> int:
	var factor := _modifiers.get_director_multiplier(
		ModifierEffect.DirectorKey.MAX_TOTAL_ALIVE_ENEMIES
	)
	return maxi(1, roundi(_config.max_total_alive_enemies * factor))


## Der Faktor der Relikte auf die Spawnrate des Directors (die Obergrenze bleibt).
func apply_spawn_rate_mult(mult: float) -> void:
	if _director != null:
		_director.spawn_rate_mult = mult


## Gibt dem Director eine andere Druckphase (der Lauf geht in den Endlos-Modus).
func set_overtime(overtime: OvertimeConfig) -> void:
	if _director != null:
		_director.set_overtime(overtime)


## Ein Schritt nach `elapsed_seconds` Laufzeit mit dem gedeckelten Delta in Millisekunden.
func spawn_enemies(elapsed_seconds: float, delta_ms: float) -> void:
	if _dungeon.uses_scripted_waves():
		_spawn_scheduled(elapsed_seconds, delta_ms)
	if _director != null and not _boss_hook.is_director_paused():
		_spawn_director_packs(elapsed_seconds, delta_ms)


## Die Kopien, die Tode abgespalten haben (Affix "Teilend"): normale Gegner mit weniger Leben und
## kleiner, solange die Obergrenze aller Gegner es zulässt.
func spawn_splits(deaths: Array[EnemyDeath], elapsed_seconds: float) -> void:
	for death in deaths:
		for split in death.splits:
			if _horde.get_alive_count() >= get_max_total_alive():
				return
			var child := _horde.spawn(
				_enemy_scaling.scale(split.enemy_id, elapsed_seconds), split.position, _rng
			)
			child.hp = split.hp
			child.size_scale = split.size_scale
			child.elite = split.look
			child.has_entered_world = split.has_entered_world


func _spawn_scheduled(elapsed_seconds: float, delta_ms: float) -> void:
	var to_spawn := _schedule.advance(
		elapsed_seconds, delta_ms, _horde.count_alive_by_id(), get_max_total_alive()
	)
	var elite_chance := EliteRoll.get_chance(
		_enemy_scaling.get_elite(),
		_tier,
		elapsed_seconds / RunEnemyScaling.SECONDS_PER_MINUTE,
		_modifiers.get_director_multiplier(ModifierEffect.DirectorKey.ELITE_CHANCE)
	)
	for enemy_id in to_spawn:
		var spawn_point := (
			_get_origin() + EdgeSpawn.pick(_rng, _config.world_size, _config.spawn_margin_px)
		)
		_spawn_enemy(
			enemy_id,
			spawn_point,
			EliteRoll.roll_is_elite(elite_chance, _elite_rng),
			elapsed_seconds
		)


func _spawn_director_packs(elapsed_seconds: float, delta_ms: float) -> void:
	var spawn_plan := _director.advance(
		elapsed_seconds,
		delta_ms,
		_horde.count_alive_by_id(),
		_horde.get_alive_count(),
		get_max_total_alive(),
		_rng
	)
	var director_config := _enemy_scaling.get_director()
	for group in spawn_plan.groups:
		var positions := EdgeSpawn.pick_pack(
			group.side,
			group.along_roll,
			group.count,
			_config.world_size,
			_config.spawn_margin_px,
			director_config.pack_spread_px,
			_rng
		)
		for member_index in positions.size():
			_spawn_enemy(
				group.enemy_id,
				_get_origin() + positions[member_index],
				member_index < group.elite_count,
				elapsed_seconds
			)


## Die linke obere Ecke des Spielbereichs (auf der unendlichen Karte läuft er mit der Figur).
func _get_origin() -> Vector2:
	return _horde.get_play_area(_config).get_origin()


## Spawnt einen Gegner mit den Werten dieser Laufzeit; ein Elite bekommt dazu seine Affixe.
func _spawn_enemy(
	enemy_id: String, spawn_point: Vector2, is_elite: bool, elapsed_seconds: float
) -> void:
	var prepared := PreparedEnemy.build(
		_enemy_scaling, _content, _tier, enemy_id, is_elite, elapsed_seconds, _elite_rng
	)
	_horde.spawn(prepared.enemy_def, spawn_point, _rng, prepared.elite)
